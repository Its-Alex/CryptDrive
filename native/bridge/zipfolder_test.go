package bridge

import (
	"archive/zip"
	"bytes"
	"context"
	"io"
	"path/filepath"
	"sort"
	"testing"
)

func TestZipFolderDecryptsTreeIntoArchive(t *testing.T) {
	if err := SetConfigPassword("config password"); err != nil {
		t.Fatal(err)
	}
	call(t, "config/create", map[string]any{
		"name": "zipvault", "type": "crypt",
		"parameters": map[string]any{"remote": t.TempDir(), "password": "vault password"},
		"opt":        map[string]any{"nonInteractive": true, "obscure": true},
	})
	ctx := context.Background()
	big := bytes.Repeat([]byte("decrypted "), 50000)
	for remote, content := range map[string][]byte{
		"Trip/a.txt":        []byte("alpha"),
		"Trip/Day 1/b.bin":  big,
		"Elsewhere/out.txt": []byte("not in the archive"),
	} {
		if err := PutFile(ctx, "zipvault:", remote, content, ""); err != nil {
			t.Fatal(err)
		}
	}
	call(t, "operations/mkdir", map[string]any{"fs": "zipvault:", "remote": "Trip/Empty"})

	dstPath := filepath.Join(t.TempDir(), "Trip.zip")
	reply := call(t, "cryptdrive/zipfolder", map[string]any{
		"fs": "zipvault:Trip", "dstPath": dstPath, "prefix": "Trip", "_group": "test-zip",
	})
	if reply["files"].(float64) != 2 || reply["bytes"].(float64) != float64(len(big)+5) {
		t.Fatalf("unexpected reply: %v", reply)
	}
	stats := call(t, "core/stats", map[string]any{"group": "test-zip"})
	if stats["bytes"].(float64) < float64(len(big)) {
		t.Fatalf("progress not reported under the group: %v", stats)
	}

	archive, err := zip.OpenReader(dstPath)
	if err != nil {
		t.Fatal(err)
	}
	defer archive.Close()
	contents := map[string][]byte{}
	var names []string
	for _, entry := range archive.File {
		names = append(names, entry.Name)
		reader, err := entry.Open()
		if err != nil {
			t.Fatal(err)
		}
		contents[entry.Name], err = io.ReadAll(reader)
		reader.Close()
		if err != nil {
			t.Fatal(err)
		}
	}
	sort.Strings(names)
	want := []string{"Trip/", "Trip/Day 1/", "Trip/Day 1/b.bin", "Trip/Empty/", "Trip/a.txt"}
	if len(names) != len(want) {
		t.Fatalf("archive holds %v, want %v", names, want)
	}
	for i := range want {
		if names[i] != want[i] {
			t.Fatalf("archive holds %v, want %v", names, want)
		}
	}
	if string(contents["Trip/a.txt"]) != "alpha" || !bytes.Equal(contents["Trip/Day 1/b.bin"], big) {
		t.Fatal("archived content differs from the vault's")
	}
}
