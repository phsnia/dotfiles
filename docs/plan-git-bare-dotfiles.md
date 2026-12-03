# Plan: Thay cơ chế symlink bằng git bare (Arch Linux)

## Context

Ở `HEAD`, stage `dotfiles` trong `linux/arch/bootstrap.sh` tạo symlink:

- `~/.bashrc` → `linux/arch/.bashrc`
- `~/.config/{i3,alacritty,git,tmux,ssh}` → `linux/arch/.config/*`

Worktree hiện tại **đã có bản nháp chưa commit** của việc chuyển sang git bare:

- Move `linux/arch/.bashrc` + `linux/arch/.config/` → `linux/.bashrc` + `linux/.config/`
- `bootstrap.sh`: bỏ `link_config`, thêm bare repo `~/.dotfiles` với work-tree `$HOME`
- Cập nhật `.gitignore`, `linux/arch/README.md`, `linux/arch/arch-architecture.md`
- Chỉ chia sẻ Claude Code skills: `shared/.claude/skills/` (map vào `~/.claude/skills`).
  Settings/agents/credentials của Claude ở lại máy. Config OpenCode nằm ở
  `linux/.config/opencode/` (đã loại `service.json` và runtime). Seed đọc thêm `shared/`.

Vì vậy plan này **không viết lại từ đầu**: chốt phần move, sửa 2 lỗi dữ liệu trong bản nháp, rồi verify.

## Diagnosis (lỗi trong bản nháp)

1. **`remove_legacy_links` không xoá được symlink `.config/*`** — `bootstrap.sh:210-220` dùng
   `readlink -f`. Sau khi move, target trỏ tới `linux/arch/.config/<name>` đã bị xoá. GNU
   `readlink -f` trả rỗng khi một component giữa đường dẫn không tồn tại, nên điều kiện
   `[[ "$target" == "$REPO_DIR"/* ]]` sai → symlink còn lại → `git checkout -f` fail khi
   tạo directory cùng tên.
2. **Mất file machine-local** — `.config/git/local`, `.config/git/.env`, `.config/ssh/local`
   trước đây nằm trong repo và được expose qua symlink directory. Bản nháp xoá symlink
   nhưng không migrate; `ssh/local` chỉ được seed từ `local.example` nên **không phải bản
   thật**. Đây là mất git identity/credentials.
3. **Chưa commit move** — script seed bare repo từ `HEAD:linux`, nên trước khi commit nó
   vẫn đọc layout cũ (hoặc không thấy `linux/.config`).
4. **`~/.dotfiles` tồn tại nhưng không phải repo** — script bỏ qua init rồi fail ở lệnh git
   tiếp theo với thông báo khó hiểu.
5. **README "Managing"** chưa nói rõ sau khi cài, `~/.dotfiles` là nguồn chân lý; chạy lại
   bootstrap không sync ngược từ repo installer.

## Stack

- Bash 5, git, shellcheck (nếu có)
- Không có test runner → verify thủ công bằng `HOME` tạm

## Steps

### Step 1: Chốt việc move file (blocking)

**Files**: `linux/.bashrc`, `linux/.config/**`, `linux/arch/.gitignore` (xoá), `.gitignore` (root)

**Changes**:
- `git add -A linux .gitignore`, commit phần move (commit local, không push).
- Giữ `linux/arch/` cho `bootstrap.sh`, `packages.txt`, docs.
- Root `.gitignore` đã có các mục `linux/.config/{git/local,git/.env,ssh/local,...}`; giữ nguyên.

**Depends on**: none

**Test**:
```bash
git ls-tree -r --name-only HEAD:linux | grep -E '^(\.bashrc|\.claude|\.config/)'
# phải có .bashrc, .claude/..., .config/..., không còn arch/.bashrc hay arch/.config
```

### Step 2: Sửa cleanup symlink cũ

**File**: `linux/arch/bootstrap.sh` — `remove_legacy_links` (khoảng dòng 210-220)

**Changes**: đọc raw link target thay vì canonicalize:

```bash
target="$(readlink "$path")"
if [[ "$target" == "$REPO_DIR"/* ]]; then
    step 1 "Removing old symlink $path"
    rm -f "$path"
fi
```

Link cũ do script tạo bằng `ln -s "$src"` với `$src` absolute, nên raw target luôn khớp
`$REPO_DIR/*`. Không cần `readlink -f`.

**Depends on**: Step 1

**Test**: tạo symlink dangling `$HOME/.config/i3 -> <repo>/linux/arch/.config/i3`, source
script, gọi `remove_legacy_links`; symlink phải biến mất.

### Step 3: Migrate file machine-local trước khi xoá symlink

**File**: `linux/arch/bootstrap.sh`

**Changes**: thêm hằng số + 2 helper, gọi đúng thứ tự trong `dotfiles()`:

```bash
readonly -a LOCAL_PATHS=(
    .config/git/local
    .config/git/.env
    .config/ssh/local
)
readonly MIGRATE_DIR="$HOME/.dotfiles-migrate"

migrate_local_files() {
    local rel
    for rel in "${LOCAL_PATHS[@]}"; do
        [[ -f "$HOME/$rel" ]] || continue
        install -D -m 600 "$HOME/$rel" "$MIGRATE_DIR/$rel"
    done
}

restore_local_files() {
    local rel
    for rel in "${LOCAL_PATHS[@]}"; do
        [[ -f "$MIGRATE_DIR/$rel" && ! -e "$HOME/$rel" ]] || continue
        install -D -m 600 "$MIGRATE_DIR/$rel" "$HOME/$rel"
    done
    rm -rf "$MIGRATE_DIR"
}
```

Thứ tự mới trong `dotfiles()`:

```text
migrate_local_files      # đọc xuyên symlink cũ
remove_legacy_links
backup_existing_dotfiles
git ... checkout -f
restore_local_files      # trả file thật về $HOME/.config
ssh shim + seed ssh/local từ example (chỉ khi vẫn thiếu)
```

`install` follow symlink nên đọc được file thật trước khi link bị xoá. Sau checkout,
các path này bị `info/exclude` nên git không tạo đè.

**Depends on**: Step 2

**Test**: `HOME` tạm, tạo `~/.config/git -> <repo>/linux/.config/git` (hoặc path cũ) có
`local` + `.env`; chạy `dotfiles`; file phải còn nội dung, mode `600`, và
`~/.config/git` là directory thật.

### Step 4: Validate `~/.dotfiles`

**File**: `linux/arch/bootstrap.sh` — `dotfiles()`

**Changes**: thêm nhánh `elif` sau khối init:

```bash
elif ! git --git-dir="$DOTFILES_REPO" rev-parse --git-dir &>/dev/null; then
    error "$DOTFILES_REPO exists but is not a git repo"
    exit 1
fi
```

Giữ nguyên hành vi: nếu repo đã tồn tại thì **không reseed** (nguồn chân lý là `~/.dotfiles`,
tránh ghi đè commit của người dùng).

**Depends on**: Step 1

**Test**: tạo `$HOME/.dotfiles` là file/dir thường; chạy stage phải báo lỗi rõ ràng, exit 1.

### Step 5: Cho phép source để test + cập nhật docs

**Files**: `linux/arch/bootstrap.sh`, `linux/arch/README.md`

**Changes**:
- Dòng cuối: `if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi` để test gọi
  trực tiếp từng stage mà không chạy `pacman -Syu`.
- README mục "Managing": nói rõ sau cài `~/.dotfiles` là nguồn chân lý; sửa file trong
  `~/.config` rồi commit bằng alias; chạy lại bootstrap **không** sync từ repo installer;
  file bị ghi đè được backup thành `.bak`.
- README: ghi chú migration copy `git/local`, `git/.env`, `ssh/local`.

**Depends on**: Step 3

**Test**: `bash -n linux/arch/bootstrap.sh`; source script rồi gọi `usage` không chạy main.

### Step 6: Verify end-to-end

**Commands**:
```bash
bash -n linux/arch/bootstrap.sh
shellcheck -S warning linux/arch/bootstrap.sh   # nếu có
```

Kịch bản temp `HOME` (Linux/WSL/container):

1. Tạo symlink cũ: `~/.bashrc`, `~/.config/i3`, `~/.config/git`, `~/.config/ssh`.
2. Tạo `git/local`, `git/.env`, `ssh/local` trong repo path cũ.
3. `HOME=$tmp bash -c 'source linux/arch/bootstrap.sh; dotfiles'`.
4. Assert:
   - Không còn symlink dưới `~/.config`, `.bashrc` là file thật.
   - 3 file local còn đúng nội dung, mode 600.
   - `git --git-dir="$HOME/.dotfiles" rev-parse --is-bare-repository` → `true`.
   - `git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" ls-files` chỉ có path home-relative
     (`.bashrc`, `.config/...`), không có prefix `linux/`.
   - Chạy `dotfiles` lần 2: idempotent, không mất file.

**Depends on**: Steps 1-5

## Risks

| Risk | Mitigation |
| --- | --- |
| Mất git credentials/identity (`git/local`, `git/.env`, `ssh/local`) | Step 3 migrate trước khi xoá symlink |
| Ghi đè config người dùng đã sửa | `backup_existing_dotfiles` tạo `.bak`; verify trong Step 6 |
| `readlink` raw không khớp nếu link cũ là relative | Link cũ do script tạo luôn absolute; nếu gặp relative, fallback `readlink -f` khi non-empty |
| `~/.dotfiles` đã tồn tại sai kiểu | Step 4 validate và báo lỗi |
| `~/.config/rofi`, `tealdeer` giờ được checkout (trước không link) | Đây là behavior change có chủ đích; README đã liệt kê |
| Bare repo là snapshot one-way, không push được lên origin của installer | Document ở Step 5; không push trong phạm vi này |
| `checkout -f` xoá thay đổi chưa commit trong `~/.dotfiles` work-tree | Backup trước; người dùng commit trong `~/.dotfiles` là workflow chính |

## Out of scope

- Debian (`linux/debian/`).
- Sync hai chiều / tự động `dotfiles pull` từ repo installer.
- Thay bằng stow/chezmoi.
- Migrate các config machine-local khác (`Thunar`, `pulse`, `dconf`, ...) — chúng vốn là
  directory thật, không đi qua symlink cũ.
- Windows dotfiles.
