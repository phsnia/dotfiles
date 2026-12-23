# Largest folders under a path; the CLI form of win/scan-size.ps1.
#   powershell -ExecutionPolicy Bypass -File scan.ps1 size [path] [-t top] [-d depth]

. "$PSScriptRoot\..\kernel\cli.ps1"

##
# @brief Print the largest folders under a path.
# @param path Folder to scan, default the current folder.
# @param -t Folders to print per level.
# @param -d Levels to print.
##
function scan_size {
    $opt = @{}
    for ($i = 0; $i -lt $args.Count; $i++) {
        switch -CaseSensitive ($args[$i]) {
            { $_ -in '-t', '--top' }   { $opt.Top = [int]$args[++$i] }
            { $_ -in '-d', '--depth' } { $opt.Depth = [int]$args[++$i] }
            { $_ -like '-*' -and $_ -notin '-t', '--top', '-d', '--depth' } { die "unknown option: $_" }
            default { $opt.Path = $_ }
        }
    }
    & "$PSScriptRoot\..\..\..\scan-size.ps1" @opt
}

cli_init 'scan.ps1' '0.1.0' 'Report the largest folders under a path.'
cli_add size 'Print the largest folders: [path] [-t top] [-d depth]' 'scan_size'
cli_run @args
