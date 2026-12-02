package main

import (
	"os"
	"os/exec"
	"slices"
	"strings"
	"testing"

	tea "charm.land/bubbletea/v2"
)

// Published Ulrich Drepper SHA-512 crypt reference test vector.
func TestSha512CryptVector(t *testing.T) {
	got := sha512Crypt("Hello world!", "saltstring")
	want := "$6$saltstring$svn8UoSVapNtMuq1ukKS4tPQd8iKwSMHWjl/O817G3uBnIFNjnQJuesI68u4OTLiBFdcbYEdFCoEOfaS35inz1"
	if got != want {
		t.Fatalf("sha512Crypt mismatch:\n got: %s\nwant: %s", got, want)
	}
}

func TestHashPasswordFormat(t *testing.T) {
	h, err := hashPassword("tsukuyomi-secret")
	if err != nil {
		t.Fatalf("hashPassword failed: %v", err)
	}
	if !strings.HasPrefix(h, "$6$rounds=100000$") || len(h) != 120 {
		t.Fatalf("unexpected hash format: %q (len=%d)", h, len(h))
	}
}

func TestDryRunWizardTransition(t *testing.T) {
	m := initialModel(true)
	if m.state != stepIntro {
		t.Fatalf("expected initial state intro, got %s", m.state)
	}
	if m.selectedBrowserPkg() != "brave-bin" {
		t.Fatalf("expected default recommended browser brave-bin, got %s", m.selectedBrowserPkg())
	}
	next, _ := m.onKey("enter") // intro -> welcome
	if next.(model).state != stepWelcome {
		t.Fatalf("expected state welcome after intro, got %s", next.(model).state)
	}
	next, _ = next.(model).onKey("enter") // welcome -> locale
	next, _ = next.(model).onKey("enter") // -> timezone
	next, _ = next.(model).onKey("enter") // -> network
	next, _ = next.(model).onKey("enter") // -> browser
	nm := next.(model)
	if nm.state != stepBrowser {
		t.Fatalf("expected state browser after network, got %s", nm.state)
	}
	if !nm.flatpak || !slices.Contains(buildInstallEnv(nm), "TSUKUYOMI_FLATPAK=true") {
		t.Fatal("expected the recommended Flatpak selection to reach the backend")
	}
	toggled, _ := nm.onKey("space")
	nm = toggled.(model)
	if nm.flatpak || !slices.Contains(buildInstallEnv(nm), "TSUKUYOMI_FLATPAK=false") {
		t.Fatal("expected skipping Flatpak to reach the backend")
	}
	next, _ = nm.onKey("enter") // -> disk
	if next.(model).state != stepDisk {
		t.Fatalf("expected state disk after browser, got %s", next.(model).state)
	}
}

func TestIntroTimerAdvancesToWelcome(t *testing.T) {
	m := initialModel(true)
	if v := m.View(); !strings.Contains(v.Content, "TSUKUYOMI OS INSTALLER") {
		t.Fatalf("expected intro banner view, got:\n%s", v.Content)
	}
	var cur tea.Model = m
	for i := 0; i < 60; i++ {
		cur, _ = cur.Update(introTickMsg{})
	}
	if cur.(model).state != stepWelcome {
		t.Fatalf("expected intro ticks to transition to welcome, got %s", cur.(model).state)
	}
}

func TestDryRunSidebarRender(t *testing.T) {
	m := initialModel(true)
	m.state = stepWelcome
	m.w = 110
	m.h = 34
	v := m.View()
	if !strings.Contains(v.Content, "INSTALL STEPS") || !strings.Contains(v.Content, "Browser") {
		t.Fatalf("expected sidebar with INSTALL STEPS and Browser in view")
	}
}

func TestDryRunBackendScript(t *testing.T) {
	m := initialModel(true)
	m.username = "constantine"
	m.password = "secret123"
	m.passConfirm = "secret123"
	hash, err := hashPassword(m.password)
	if err != nil {
		t.Fatal(err)
	}
	m.passwordHash = hash

	cmd := exec.Command("../backend/tsukuyomi-install")
	env := buildInstallEnv(m)
	for _, entry := range env {
		if strings.HasPrefix(entry, "TSUKUYOMI_PASSWORD_HASH=") || strings.HasPrefix(entry, "TSUKUYOMI_LUKS_PASSPHRASE=") {
			t.Fatalf("secrets must not be placed in buildInstallEnv: %s", entry)
		}
	}
	sr, sw, err := os.Pipe()
	if err != nil {
		t.Fatal(err)
	}
	cmd.ExtraFiles = []*os.File{sr}
	cmd.Env = append(env, "TSUKUYOMI_SECRETS_FD=3")
	go func() {
		defer sw.Close()
		_, _ = sw.WriteString("TSUKUYOMI_PASSWORD_HASH=" + m.passwordHash + "\nTSUKUYOMI_LUKS_PASSPHRASE=\n")
	}()
	out, err := cmd.CombinedOutput()
	_ = sr.Close()
	if err != nil {
		t.Fatalf("dry-run backend failed: %v\n%s", err, string(out))
	}
	s := string(out)
	if !strings.Contains(s, "@@TSUKUYOMI_DONE") || !strings.Contains(s, "brave-bin") {
		t.Fatalf("expected @@TSUKUYOMI_DONE and brave-bin in backend output, got:\n%s", s)
	}
}

func TestDoneExitActions(t *testing.T) {
	origCmd := exitCommand
	origFile := exitActionFile
	defer func() {
		exitCommand = origCmd
		exitActionFile = origFile
	}()

	marker := t.TempDir() + "/exit-action"
	exitActionFile = marker

	var calls []string
	exitCommand = func(name string, args ...string) *exec.Cmd {
		calls = append(calls, strings.TrimSpace(name+" "+strings.Join(args, " ")))
		return exec.Command("true")
	}

	m := initialModel(true)
	m.state = stepDone
	m.doneCursor = 0
	next, _ := m.onKey("enter")
	if got := next.(model).exitAction; got != "reboot" {
		t.Fatalf("expected exitAction reboot, got %q", got)
	}
	if len(calls) != 0 {
		t.Fatalf("expected no exit command run inside Update, got %v", calls)
	}

	if err := applyExit("reboot", false); err != nil {
		t.Fatalf("applyExit(reboot) failed: %v", err)
	}
	if got := strings.Join(calls, "; "); got != "sync; systemctl reboot" {
		t.Fatalf("unexpected commands: %q", got)
	}
	if data, err := os.ReadFile(marker); err != nil || strings.TrimSpace(string(data)) != "reboot" {
		t.Fatalf("expected marker file reboot, got %q err=%v", string(data), err)
	}
	if err := applyExit("shell", false); err != nil {
		t.Fatalf("applyExit(shell) failed: %v", err)
	}
	if len(calls) != 2 {
		t.Fatalf("expected shell exit not to execute extra commands, got %v", calls)
	}
	if err := applyExit("reboot", true); err != nil {
		t.Fatalf("applyExit dry-run failed: %v", err)
	}
	if len(calls) != 2 {
		t.Fatalf("expected dry-run not to execute reboot, got %v", calls)
	}
}

func TestInstallLogKeepsLatestErrorVisible(t *testing.T) {
	m := model{
		stageIdx:   4,
		installLog: []string{strings.Repeat("long output ", 50), "pacman: disk is full"},
		installErr: "exit status 1",
	}
	view := m.viewInstall(44, 17)
	if strings.Count(view, "\n") >= 17 {
		t.Fatalf("install log exceeds available rows:\n%s", view)
	}
	if !strings.Contains(view, "pacman: disk is full") || !strings.Contains(view, "Installation failed") {
		t.Fatalf("latest error missing from install log:\n%s", view)
	}
}

func TestKeyDiskValidatesAndAvoidsDoubleToggle(t *testing.T) {
	m := initialModel(true)
	m.state = stepDisk
	m.encrypt = true
	m.luksPass = "abc"
	m.luksConf = "abc"
	m.diskFocus = 0

	next, _ := m.onKey("enter")
	nm := next.(model)
	if nm.state != stepDisk || nm.errMsg == "" {
		t.Fatalf("expected diskFocus=0 enter to enforce LUKS validation, got state=%s err=%q", nm.state, nm.errMsg)
	}

	m.encrypt = false
	m.diskFocus = 4
	origSnap := m.snapshots
	next, _ = m.onKey("enter")
	nm = next.(model)
	if nm.state != stepIdentity || nm.snapshots != origSnap {
		t.Fatalf("expected enter on snapshots to advance without flipping value, got state=%s snapshots=%v (want %v)", nm.state, nm.snapshots, origSnap)
	}
}

func TestBackspaceTextUTF8(t *testing.T) {
	s := "月読テスト"
	if !backspaceText(&s) || s != "月読テス" {
		t.Fatalf("UTF-8 backspace corrupted string: got %q", s)
	}
}

func TestSplitNmcliFieldsEscapedColon(t *testing.T) {
	parts := splitNmcliFields(`*:Home\:5G:85:WPA2`)
	if len(parts) != 4 || parts[1] != "Home:5G" || parts[2] != "85" || parts[3] != "WPA2" {
		t.Fatalf("unexpected nmcli split: %#v", parts)
	}
}
