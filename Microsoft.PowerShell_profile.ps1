#. $env:PWSH_PLAY/get-Speak.ps1
#. $env:PWSH_PLAY/get-function.ps1
#. $env:PWSH_PLAY/Get-ChildNamespace.ps1
. $env:PWSH_PLAY/run-gui.ps1
#. $env:PWSH_PLAY/easyerror.ps1
#. $env:PWSH_PLAY/bash-env.ps1
Remove-PSReadLineKeyHandler -Chord Escape
# 使用 VS Code PowerShell Light+ 语法高亮配色，浅色主题适用
Set-PSReadLineOption -EditMode "Windows" -ContinuationPrompt '' -Colors  @{
        Keyword                = $PSStyle.Foreground.FromRGB(0x795E26)  # 棕色
        String                 = $PSStyle.Foreground.FromRGB(0xA31515)  # 深红
        Command                = $PSStyle.Foreground.FromRGB(0x001EDD)  # 蓝色
        Parameter              = $PSStyle.Foreground.FromRGB(0x9A9A9A)  # 灰色
        Variable               = $PSStyle.Foreground.FromRGB(0x0451A5)  # 深蓝
        Number                 = $PSStyle.Foreground.FromRGB(0x098658)  # 绿色
        Member                 = $PSStyle.Foreground.FromRGB(0x567A46)  # 橄榄绿
        Type                   = $PSStyle.Foreground.FromRGB(0x267F99)  # 青色
        Comment                = $PSStyle.Foreground.FromRGB(0x5A9D4B)  # 绿色注释
        Default                = $PSStyle.Foreground.FromRGB(0x000000)
        ListPredictionSelected = $PSStyle.Background.FromRGB(0x3A3A3A)
        ListPredictionTooltip  = $PSStyle.Foreground.FromRGB(0x888888)
        InlinePrediction       = $PSStyle.Foreground.FromRGB(0x888888)
        ContinuationPrompt     = $PSStyle.Foreground.FromRGB(0xAAAAAA)
        Emphasis               = $PSStyle.Foreground.FromRGB(0x795E26)
        Error                     = $PSStyle.Foreground.FromRGB(0xFF0000)  # 红色错误
        Selection                 = $PSStyle.Background.FromRGB(0xADD8E6)  # 浅蓝选中
        Operator                  = $PSStyle.Foreground.FromRGB(0x808080)  # 灰色操作符
    }
function prompt {
    $esc = [char]27
    $pc = 'ubuntu:pwsh'
    $path = (Get-Location).Path.Replace($HOME, '~')
    "${pc}:$esc[92m$path$esc[0m`$ "
}

Set-PSReadLineOption -PromptText '$ '


# 加载~/.config/environment.d/*.conf的环境变量
$generator = '/usr/lib/systemd/user-environment-generators/30-systemd-environment-d-generator'
foreach ($line in (& $generator)) {
    $name, $value = $line.Split('=', 2)
    [Environment]::SetEnvironmentVariable($name, $value)
}
#加载unix 的/bin 和/usr/bin 下命令补全的db
if(-not (Get-Module -ListAvailable Microsoft.PowerShell.UnixTabCompletion)){Install-PSResource Microsoft.PowerShell.UnixTabCompletion -Scope CurrentUser -AcceptLicense}
Set-PSReadLineKeyHandler -Key Tab -ScriptBlock {
    param($key, $arg)
    Import-Module Microsoft.PowerShell.UnixTabCompletion -Global
    Set-PSReadLineKeyHandler -Key Tab -Function TabCompleteNext
    [Microsoft.PowerShell.PSConsoleReadLine]::TabCompleteNext($key, $arg)
}
# 模块只为 /usr/bin 等系统目录中的命令注册补全；此处手动补登用户目录下的命令（如 pixi）
function Register-UnixTabCompletionExtra {
    param([Parameter(Mandatory)][string[]]$Command)
    $ecProp = [System.Management.Automation.Runspaces.Runspace].GetProperty('ExecutionContext', [System.Reflection.BindingFlags]'NonPublic,Instance')
    $ec = $ecProp.GetValue([System.Management.Automation.Runspaces.Runspace]::DefaultRunspace)
    $napProp = $ec.GetType().GetProperty('NativeArgumentCompleters', [System.Reflection.BindingFlags]'NonPublic,Instance')
    $table = $napProp.GetValue($ec)
    if ($null -eq $table) { return }
    foreach ($cmd in $Command) {
        $table[$cmd] = [scriptblock]::Create("param(`$wordToComplete,`$commandAst,`$cursorPosition)[Microsoft.PowerShell.UnixTabCompletion.UnixUtilCompletion]::CompleteCommand('$cmd',`$wordToComplete,`$commandAst,`$cursorPosition)")
    }
}
function pixi{  param(
        [Parameter(ValueFromRemainingArguments)]
        [string[]]$Args
    )
    remove-Item Function:pixi;Register-UnixTabCompletionExtra -Command pixi;pixi @Args}
function bun{  param(
        [Parameter(ValueFromRemainingArguments)]
        [string[]]$Args
    )
    remove-Item Function:bun;Register-UnixTabCompletionExtra -Command bun;bun @Args }



function search-ico { fdfind -a -HI -t f -e desktop . /usr/share/applications ~/.local/share/applications /var/lib/flatpak/exports/share/applications ~/.local/share/flatpak/exports/share/applications 2>$null|Get-Item|sls $args}

function search-pkgsource { grep -r @args /etc/apt/sources* }

function get-history {
        [Parameter(ValueFromRemainingArguments)]
        [string[]]$Args
        Get-Content (Get-PSReadLineOption).HistorySavePath | Select-String @args
}

function win10 {
	run-gui bash -c virt-manager
}

Function rm { trash-put @args }
Set-Alias -Name ls -Value Get-ChildItem

# esp dev
function Invoke-Idf {
	if(get-item /dev/ttyUSB*){if((get-item /dev/ttyUSB*).UnixMode -ne 'crw-rw-rw-'){sudo chmod 666 /dev/ttyUSB*}}
    if(Test-Path /home/bakamake/.espressif/){. "$HOME/dev/esp-idf/export.ps1" > $null && & "$HOME/dev/esp-idf/tools/idf.py" @args}
    remove-alias idf.py;remove-alias idf
}
set-alias -name idf.py -value Invoke-Idf -Scope Global -Force
set-alias -name idf -value Invoke-Idf -Scope Global -Force
# # 安卓 dev
# # sudo apt install default-jdk
# $env:JAVA_HOME='/usr/lib/jvm/java-21-openjdk-amd64'
# # android sdk
# $env:ANDROID_HOME='~/Android/Sdk'
# $env:ANDROID_SDK_ROOT='~/Android/Sdk'
# # $env:ANDROID_USER_HOME='~/Android'# ANDROID_EMULATOR_HOME default eq ANDROID_USER_HOME  # ANDROID_AVD_HOME default eq  ANDROID_EMULATOR_HOME/avd/

Set-Alias -name vim -value nvim
Set-Alias -name nano -value nvim
Set-Alias -name gedit -value nvim
Set-Alias -name code -value nvim
Set-Alias -name ag -value ast-grep

# 测试区
# function agcode {
#      $lang = 'python'
#  
#      for ($i = 0; $i -lt $args.Count; $i++) {
#          if ($args[$i] -in @('-l', '--lang', '--language')) {
#              $lang = $args[$i + 1]
#              break
#          }
#      }
#  
#      $records = [System.Collections.Generic.List[object]]::new()
#      $lines = [System.Collections.Generic.List[string]]::new()
#  
#      & ast-grep @args --json=stream | ForEach-Object {
#          $item = $_ | ConvertFrom-Json
#  
#          $codeLines = @($item.text.TrimEnd("`r", "`n") -split '\r\n|\n|\r')
#          $start = $lines.Count
#  
#          foreach ($line in $codeLines) {
#              $lines.Add($line)
#          }
#  
#          $records.Add([pscustomobject]@{
#              File   = $item.file
#              Line   = $item.range.start.line + 1
#              Column = $item.range.start.column + 1
#              Start  = $start
#              Count  = $codeLines.Count
#          })
#      }
#  
#      if ($records.Count -eq 0) { return }
#  
#      $colored = @(
#          $lines.ToArray() |
#              bat -l $lang --color always --style plain --paging never --wrap never
#      )
#  
#      if ($colored.Count -ne $lines.Count) {
#          Write-Warning "bat 输出行数不匹配：$($colored.Count)/$($lines.Count)"
#          return
#      }
#  
#      foreach ($record in $records) {
#          [Console]::WriteLine(
#              "$($record.File):$($record.Line):$($record.Column)"
#          )
#  
#          for ($i = 0; $i -lt $record.Count; $i++) {
#              [Console]::WriteLine($colored[$record.Start + $i])
#          }
#  
#          [Console]::WriteLine("`e[0m")
#      }
#  }
# function ctagscode {
#     $records = [System.Collections.Generic.List[object]]::new()
#     $groups = @{}
# 
#     if (-not $args) { $args = @('.') }
# 
#     $format = "%N`t%K`t%n`t%F`t%C"
# 
#     & ctags -x -R "--_xformat=$format" @args | ForEach-Object {
#         $parts = $_ -split "`t", 5
#         if ($parts.Count -ne 5) { return }
# 
#         $name, $kind, $number, $file, $code = $parts
#         $lang = [IO.Path]::GetExtension($file).TrimStart('.')
#         if (-not $lang) { $lang = 'txt' }
# 
#         $index = $records.Count
#         $records.Add([pscustomobject]@{
#             Prefix = "$name $kind $number $file "
#             Code   = $code
#             Color  = $null
#         })
# 
#         if (-not $groups.ContainsKey($lang)) {
#             $groups[$lang] = [System.Collections.Generic.List[int]]::new()
#         }
# 
#         $groups[$lang].Add($index)
#     }
# 
#     foreach ($lang in $groups.Keys) {
#         $indices = $groups[$lang]
# 
#         $codes = foreach ($i in $indices) {
#             $records[$i].Code
#         }
# 
#         $colored = @(
#             $codes | bat -l $lang --color always --style plain --paging never --wrap never
#         )
# 
#         if ($colored.Count -ne $indices.Count) {
#             Write-Warning "bat 输出行数不匹配：$lang"
#             continue
#         }
# 
#         for ($i = 0; $i -lt $indices.Count; $i++) {
#             $records[$indices[$i]].Color = $colored[$i]
#         }
#     }
# 
#     foreach ($record in $records) {
#         if ($null -ne $record.Color) {
#             [Console]::WriteLine("$($record.Prefix)$($record.Color)`e[0m")
#         }
#         else {
#             [Console]::WriteLine("$($record.Prefix)$($record.Code)")
#         }
#     }
# }
# 
# 
# function nvim_push {
#     param([Parameter(Mandatory, Position = 0)][string]$Target)
#     $localNvim = '/tmp/nvim-linux-arm64.appimage';Invoke-WebRequest 'https://github.com/neovim/neovim/releases/download/nightly/nvim-linux-arm64.appimage' -OutFile $localNvim
#     ssh $Target 'mkdir -p "$HOME/.config" "$HOME/.local/share" "$HOME/.local/bin"'
#     scp -rp "$HOME/.config/nvim" "${Target}:~/.config/"
#     scp -rp "$HOME/.local/share/nvim" "${Target}:~/.local/share/"
#     scp -p $localNvim "${Target}:~/.local/bin/nvim"
#     ssh $Target 'chmod +x "$HOME/.local/bin/nvim"'
# }
# 
