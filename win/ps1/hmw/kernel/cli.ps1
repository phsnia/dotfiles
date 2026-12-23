# /// CLI ///
# Subcommands: cli_init, cli_add for each command, then cli_run @args.

. "$PSScriptRoot\core.ps1"

##
# @brief Set the program details and reset the commands.
# @param Name Program name.
# @param Version Version string.
# @param Description Text above the command list.
##
function cli_init([string]$Name = 'cli', [string]$Version = '0.1.0', [string]$Description = '') {
    $global:HMW_CLI = @{ Name = $Name; Version = $Version; Description = $Description; Commands = @{} }
}

##
# @brief Register a subcommand.
# @param Name Command name.
# @param Description Text in the command list.
# @param Handler Function to call.
##
function cli_add([string]$Name, [string]$Description, $Handler) {
    $global:HMW_CLI.Commands[$Name] = @{ Description = $Description; Handler = $Handler }
}

##
# @brief Print the usage message and command list.
##
function cli_usage {
    "Usage: $($HMW_CLI.Name) <command> [args...]"
    if ($HMW_CLI.Description) { ''; $HMW_CLI.Description }
    if ($HMW_CLI.Commands.Count) {
        ''; 'Commands:'
        foreach ($n in ($HMW_CLI.Commands.Keys | Sort-Object)) { '  {0,-14} {1}' -f $n, $HMW_CLI.Commands[$n].Description }
    }
    ''
    '  {0,-14} {1}' -f 'help', 'Show this message'
    '  {0,-14} {1}' -f 'version', 'Show the version'
}

##
# @brief Run a command. Throws when it is missing or unknown.
# @param args Command name, then its arguments.
##
function cli_run {
    $command = "$($args[0])"
    $rest = @($args | Select-Object -Skip 1)
    if (-not $command) { cli_usage | Write-Host; die 'no command given' }
    if ($command -in 'help', '-h', '--help') { return cli_usage }
    if ($command -in 'version', '-v', '--version') { return "$($HMW_CLI.Name) $($HMW_CLI.Version)" }
    $entry = $HMW_CLI.Commands[$command]
    if (-not $entry) { cli_usage | Write-Host; die "Unknown command: $command" }
    & $entry.Handler @rest
}
