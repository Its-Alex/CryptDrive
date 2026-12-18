package bridge

import (
	"archive/zip"
	"context"
	"errors"
	"io"
	"os"
	"path"
	"sort"

	"github.com/rclone/rclone/fs"
	"github.com/rclone/rclone/fs/accounting"
	"github.com/rclone/rclone/fs/cache"
	"github.com/rclone/rclone/fs/rc"
	"github.com/rclone/rclone/fs/walk"
)

func init() {
	rc.Add(rc.Call{
		Path:  "cryptdrive/zipfolder",
		Fn:    rcZipFolder,
		Title: "Write a folder of a remote, decrypted, into a local zip file.",
		Help: `Parameters:

- fs - the folder to archive, e.g. "vault:Photos/2024"
- dstPath - absolute path of the zip file to create (replaced if it exists)
- prefix - (optional) folder name every entry is stored under, e.g. "2024"

Entries are stored uncompressed; empty folders are kept. Transfer progress
is reported in core/stats under the call's _group.

Returns:

- files - number of files written
- bytes - total size of those files
`,
	})
}

func rcZipFolder(ctx context.Context, in rc.Params) (rc.Params, error) {
	fsString, err := in.GetString("fs")
	if err != nil {
		return nil, err
	}
	dstPath, err := in.GetString("dstPath")
	if err != nil {
		return nil, err
	}
	prefix, err := in.GetString("prefix")
	if rc.NotErrParamNotFound(err) {
		return nil, err
	}
	files, size, err := ZipFolder(ctx, fsString, dstPath, prefix)
	if err != nil {
		return nil, err
	}
	return rc.Params{"files": files, "bytes": size}, nil
}

// ZipFolder writes every file and folder under fsString into a new zip at
// dstPath, each entry named prefix/<path inside the folder>. A failed archive
// is removed rather than left half-written.
func ZipFolder(ctx context.Context, fsString, dstPath, prefix string) (files int, size int64, err error) {
	source, err := cache.Get(ctx, fsString)
	if errors.Is(err, fs.ErrorIsFile) {
		return 0, 0, errors.New("not a folder: " + fsString)
	}
	if err != nil {
		return 0, 0, err
	}
	var entries fs.DirEntries
	err = walk.ListR(ctx, source, "", true, -1, walk.ListAll, func(batch fs.DirEntries) error {
		entries = append(entries, batch...)
		return nil
	})
	if err != nil {
		return 0, 0, err
	}
	sort.Slice(entries, func(i, j int) bool { return entries[i].Remote() < entries[j].Remote() })

	output, err := os.Create(dstPath)
	if err != nil {
		return 0, 0, err
	}
	defer func() {
		if closeErr := output.Close(); err == nil {
			err = closeErr
		}
		if err != nil {
			_ = os.Remove(dstPath)
		}
	}()
	archive := zip.NewWriter(output)
	if prefix != "" {
		if _, err = archive.CreateHeader(&zip.FileHeader{Name: prefix + "/", Method: zip.Store}); err != nil {
			return 0, 0, err
		}
	}
	stats := accounting.Stats(ctx)
	for _, entry := range entries {
		name := path.Join(prefix, entry.Remote())
		switch item := entry.(type) {
		case fs.Directory:
			header := &zip.FileHeader{Name: name + "/", Method: zip.Store, Modified: item.ModTime(ctx)}
			if _, err = archive.CreateHeader(header); err != nil {
				return 0, 0, err
			}
		case fs.Object:
			if err = addZipEntry(ctx, archive, stats, item, name); err != nil {
				return 0, 0, err
			}
			files++
			size += item.Size()
		}
	}
	err = archive.Close()
	return files, size, err
}

func addZipEntry(ctx context.Context, archive *zip.Writer, stats *accounting.StatsInfo, object fs.Object, name string) (err error) {
	header := &zip.FileHeader{Name: name, Method: zip.Store, Modified: object.ModTime(ctx)}
	writer, err := archive.CreateHeader(header)
	if err != nil {
		return err
	}
	transfer := stats.NewTransfer(object, nil)
	defer func() { transfer.Done(ctx, err) }()
	reader, err := object.Open(ctx)
	if err != nil {
		return err
	}
	account := transfer.Account(ctx, reader).WithBuffer()
	defer fs.CheckClose(account, &err)
	_, err = io.Copy(writer, account)
	return err
}
