function Register-CommandRewrite {
    [CmdletBinding()]
    param(
        [string]$Source = 'apt',
        [string]$Target = 'aptitude',
        [string[]]$CustomExecutor = @()
    )

    # 执行器规格:
    #   WithArg          短选项,消费下一个 token 作为参数(-u root)
    #   LongWithArg      长选项,支持 "--opt val" 与 "--opt=val" 两种
    #   BareFlags        无参选项
    #   SelfFlags        整 token 即完整选项的正则(-n5、-5 这类粘连形式)
    #   Assignments      为 true 时跳过 NAME=VALUE 赋值(env FOO=1 cmd)
    #   SkipUnknownFlags 遇到未知 -x 时: true=跳过继续猜, false=放弃改写(保守)
    $specs = @{
        'sudo' = @{
            WithArg     = @('-C', '-D', '-g', '-h', '-p', '-r', '-t', '-T', '-u', '-U')
            LongWithArg = @('--user', '--group', '--host', '--prompt', '--role', '--type',
                            '--other-user', '--chdir', '--close-from', '--command-timeout')
            BareFlags   = @('-A', '-b', '-E', '-e', '-H', '-i', '-k', '-K', '-l', '-n', '-P',
                            '-s', '-v', '-V', '-X', '-S',
                            '--askpass', '--background', '--edit', '--login', '--list',
                            '--validate', '--version', '--remove-timestamp', '--reset-timestamp',
                            '--shell', '--non-interactive', '--preserve-env', '--set-home',
                            '--preserve-groups', '--bell')
            SkipUnknownFlags = $false
        }
        'doas'    = @{ WithArg = @('-u', '-C'); LongWithArg = @(); BareFlags = @('-n', '-s'); SkipUnknownFlags = $false }
        'env'     = @{ WithArg = @('-u', '-C'); LongWithArg = @('--unset', '--chdir'); BareFlags = @('-i', '-0'); Assignments = $true; SkipUnknownFlags = $false }
        'command' = @{ WithArg = @(); LongWithArg = @(); BareFlags = @('-v', '-V'); SkipUnknownFlags = $false }
        'nice'    = @{ WithArg = @('-n', '--adjustment'); LongWithArg = @(); BareFlags = @(); SelfFlags = @('^-n.+$', '^-\d+$'); SkipUnknownFlags = $false }
    }
    foreach ($c in $CustomExecutor) {
        if (-not $specs.ContainsKey($c)) {
            $specs[$c] = @{ WithArg = @(); LongWithArg = @(); BareFlags = @(); SkipUnknownFlags = $true }
        }
    }

    $handler = {
        $line = $null; $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($line, [ref]$tokens, [ref]$errors)

        $spans = [System.Collections.Generic.List[object]]::new()
        $seen  = [System.Collections.Generic.HashSet[int]]::new()
        $cmds  = $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)

        foreach ($c in $cmds) {
            $first = $c.CommandElements[0]
            if ($first -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) { continue }

            # 情形 1:Source 自身就是命令
            if ($first.Value -eq $source) {
                if ($seen.Add($first.Extent.StartOffset)) { $spans.Add($first.Extent) }
                continue
            }

            # 情形 2:Source 是某执行器的目标命令 → 状态机扫描
            $spec = $specs[$first.Value]
            if ($null -eq $spec) { continue }

            $i = 1
            $candidate = -1
            while ($i -lt $c.CommandElements.Count) {
                $e = $c.CommandElements[$i]
                if ($e -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) { $candidate = -1; break }
                $v = $e.Value

                if ($v -eq '--') { $candidate = $i + 1; break }
                if ($spec.Assignments -and $v -match '^[A-Za-z_][A-Za-z0-9_]*=') { $i++; continue }
                if ($spec.SelfFlags) {
                    $consumed = $false
                    foreach ($p in $spec.SelfFlags) { if ($v -match $p) { $i++; $consumed = $true; break } }
                    if ($consumed) { continue }
                }
                if ($spec.WithArg -contains $v) { $i += 2; continue }
                if ($v -like '--*=*') {
                    $base = $v.Substring(0, $v.IndexOf('='))
                    if ($spec.LongWithArg -contains $base) { $i++; continue }
                }
                if ($spec.LongWithArg -contains $v) { $i += 2; continue }
                if ($spec.BareFlags -contains $v) { $i++; continue }
                if ($v.StartsWith('-')) {
                    if ($spec.SkipUnknownFlags) { $i++; continue }
                    $candidate = -1; break
                }
                $candidate = $i; break
            }

            if ($candidate -gt 0 -and $candidate -lt $c.CommandElements.Count) {
                $t = $c.CommandElements[$candidate]
                if ($t -is [System.Management.Automation.Language.StringConstantExpressionAst] -and $t.Value -eq $source) {
                    if ($seen.Add($t.Extent.StartOffset)) { $spans.Add($t.Extent) }
                }
            }
        }

        if ($spans.Count -gt 0) {
            $sb = [System.Text.StringBuilder]::new($line)
            foreach ($s in ($spans | Sort-Object StartOffset -Descending)) {
                $sb.Remove($s.StartOffset, $s.EndOffset - $s.StartOffset) | Out-Null
                $sb.Insert($s.StartOffset, $Target) | Out-Null
            }
            $newLine = $sb.ToString()
            [Microsoft.PowerShell.PSConsoleReadLine]::Replace(0, $line.Length, $newLine)
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($newLine.Length)
            return   # 本次 Enter 只改写,不执行;再按一次 Enter 执行
        }

        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
    }.GetNewClosure()

    Set-PSReadLineKeyHandler -Key Enter -ScriptBlock $handler
}
set-alias -Name rcr -Value Register-CommandRewrite