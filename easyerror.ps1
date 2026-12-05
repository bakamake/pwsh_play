Set-Alias s ls
set-Alias ks ls
Set-Alias vim nvim
Set-Alias nano nvim
Set-Alias gedit nvim
Set-Alias code nvim
Set-Alias ag ast-grep





# 把容易犯错的地方写成函数了，esp dev,android dev也是
Function rm { trash-put @args }
Set-Alias -Name ls -Value Get-ChildItem

# esp dev 
function Invoke-Idf {
	if(get-item /dev/ttyUSB*){if((get-item /dev/ttyUSB*).UnixMode -ne 'crw-rw-rw-'){sudo chmod 666 /dev/ttyUSB*}}
  remove-alias idf.py;remove-alias idf
  if(Test-Path/home/bakamake/.espressif/){. "$HOME/dev/esp-idf/export.ps1" > $null && & "$HOME/dev/esp-idf/tools/idf.py" @args}
}
set-alias -name idf.py -value Invoke-Idf -Scope Global -Force
set-alias -name idf -value Invoke-Idf -Scope Global -Force

# # android dev
# # sudo apt install default-jdk
# $env:JAVA_HOME='/usr/lib/jvm/java-21-openjdk-amd64'
# # android sdk
# $env:ANDROID_HOME='~/Android/Sdk'
# $env:ANDROID_SDK_ROOT='~/Android/Sdk'
# # $env:ANDROID_USER_HOME='~/Android'# ANDROID_EMULATOR_HOME default eq ANDROID_USER_HOME  # ANDROID_AVD_HOME default eq  ANDROID_EMULATOR_HOME/avd/

