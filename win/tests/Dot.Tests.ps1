# Dot.Tests.ps1 - Pester tests for dot.ps1 (package managers are mocked).

Describe "dot.ps1" {
    . (Join-Path (Split-Path $PSScriptRoot -Parent) 'dot.ps1')

    $Manifest = Join-Path $TestDrive 'packages.conf'
    $Lock = Join-Path $TestDrive 'packages.lock'
    Set-Content $Manifest "# comment", "[scoop]", "fzf", "zed   # trailing", "[winget]", "Brave.Brave", "[mise]", "node", "npm:@fission-ai/openspec"

    Mock tool_usable { $true }
    Mock get_installed {
        if ($Tool -eq 'scoop') { @{ fzf = '1.0'; old = '2.0'; mine = '3' } }
        elseif ($Tool -eq 'mise') { @{ node = '26.15.1'; 'npm:@fission-ai/openspec' = '2.4.2' } }
        else { @{} }
    }
    Mock install_package { }
    Mock remove_package { }

    It "reads one tool from the manifest" {
        (read_entries $Manifest scoop | ForEach-Object Id) -join ',' | Should Be 'fzf,zed'
    }

    It "removes only locked packages that left the manifest" {
        Set-Content $Lock "[scoop]", "fzf=1.0", "old=2.0"
        prune_tool scoop
        Assert-MockCalled remove_package -Times 1 -Exactly -Scope It
        Assert-MockCalled remove_package -Times 1 -Scope It -ParameterFilter { $Id -eq 'old' }
    }

    It "installs the locked version, then falls back to the latest" {
        Set-Content $Lock "[scoop]", "zed=0.9"
        install_tool scoop $true
        Assert-MockCalled install_package -Times 1 -Scope It -ParameterFilter { $Id -eq 'zed' -and $Version -eq '0.9' }
        Assert-MockCalled install_package -Times 1 -Scope It -ParameterFilter { $Id -eq 'zed' -and -not $Version }
        Assert-MockCalled install_package -Times 0 -Scope It -ParameterFilter { $Id -eq 'fzf' }
    }

    It "locks listed and still-installed packages, never unrelated ones" {
        Set-Content $Lock "[scoop]", "old=2.0", "gone=1"
        lock_write
        (Get-Content $Lock) -join ';' | Should Be '[scoop];fzf=1.0;old=2.0;[winget];[mise];node=26.15.1;npm:@fission-ai/openspec=2.4.2'
    }

    It "keeps the lock when the installed query fails" {
        Set-Content $Lock "[scoop]", "fzf=1.0"
        Mock get_installed { throw 'query failed' }
        { lock_write } | Should Throw
        (Get-Content $Lock) -join ';' | Should Be '[scoop];fzf=1.0'
    }
}
