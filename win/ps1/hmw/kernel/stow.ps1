# /// Stow ///
# Link every entry of dots/ into ~/.config. Existing real paths are moved to
# ~/.dotfiles-backups, never deleted. Directories become junctions (no admin
# needed); files need a symlink (Developer Mode or an elevated shell).

. "$PSScriptRoot\core.ps1"

if (-not $STOW_TARGET_DIR) { $STOW_TARGET_DIR = Join-Path $HOME '.config' }
if (-not $STOW_BACKUP_DIR) { $STOW_BACKUP_DIR = Join-Path $HOME '.dotfiles-backups' }

##
# @brief Map a destination to its backup path.
# @param Dest Destination path.
##
function backup_path([string]$Dest) {
    $prefix = $HOME.TrimEnd('\') + '\'
    $rel = if ($Dest.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { $Dest.Substring($prefix.Length) }
           else { Split-Path $Dest -Leaf }
    Join-Path $STOW_BACKUP_DIR "$rel.bak"
}

##
# @brief Link Src to Dest, moving any real path there to the backups first.
# @param Src Source path.
# @param Dest Link path.
##
function link_config([string]$Src, [string]$Dest) {
    $Src = (Get-Item -LiteralPath $Src -Force -ErrorAction Stop).FullName
    $type = if (is_dir $Src) { 'Junction' } else { 'SymbolicLink' }

    if (is_link $Dest) {
        # Delete() drops only the link; Remove-Item -Recurse on 5.1 can empty the target.
        (Get-Item -LiteralPath $Dest -Force).Delete()
    } elseif (exists $Dest) {
        $backup = backup_path $Dest
        if (exists $backup) { $backup = "$backup.$(Get-Date -Format yyyyMMddHHmmssfff)" }
        info "Backing up existing $Dest -> $backup"
        ensure_dir (Split-Path $backup -Parent)
        Move-Item -LiteralPath $Dest -Destination $backup -ErrorAction Stop
    }
    New-Item -ItemType $type -Path $Dest -Target $Src -ErrorAction Stop | Out-Null
}

##
# @brief Link every entry of a package into the config folder.
# @param Package Package folder, default the repo's dots.
##
function stow_dots([string]$Package = (Join-Path $PSScriptRoot '..\..\..\..\dots')) {
    require_dir $Package
    ensure_dir $STOW_TARGET_DIR
    foreach ($entry in Get-ChildItem -LiteralPath $Package) {
        link_config $entry.FullName (Join-Path $STOW_TARGET_DIR $entry.Name)
    }
}
