; ЫР ТАЙМАШ — установщик для Windows (NSIS)
Unicode true
ManifestDPIAware true
!include "MUI2.nsh"
!include "x64.nsh"
!include "LogicLib.nsh"

!define APPNAME   "ЫР ТАЙМАШ"
!define COMPANY   "ЫР ТАЙМАШ"
!define VERSION   "1.0.0"
!define APPEXE    "ЫР ТАЙМАШ.exe"
!define UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\YrTaimash"
!define REGKEY    "Software\YrTaimash"
!ifndef STAGE
  !define STAGE "stage"
!endif
!ifndef OUTFILE
  !define OUTFILE "RTMash_Setup.exe"
!endif

Name "${APPNAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\${APPNAME}"
InstallDirRegKey HKLM "${REGKEY}" "InstallDir"
RequestExecutionLevel admin
SetCompressor /SOLID lzma
BrandingText "ЫР ТАЙМАШ ${VERSION}"

VIProductVersion "1.0.0.0"
VIAddVersionKey /LANG=1049 "ProductName" "ЫР ТАЙМАШ"
VIAddVersionKey /LANG=1049 "FileDescription" "Установщик ЫР ТАЙМАШ"
VIAddVersionKey /LANG=1049 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1049 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=1049 "CompanyName" "${COMPANY}"
VIAddVersionKey /LANG=1049 "LegalCopyright" "ЫР ТАЙМАШ"

!define MUI_ICON   "${STAGE}\icon.ico"
!define MUI_UNICON "${STAGE}\icon.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APPEXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Запустить ЫР ТАЙМАШ"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Russian"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "ЫР ТАЙМАШ работает только на 64-битной Windows 10 или 11."
    Abort
  ${EndIf}
  SetRegView 64
FunctionEnd

; WebView2 Runtime нужен для окна игры (в Windows 11 он уже есть)
Function CheckWebView2
  ReadRegStr $0 HKLM "SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" "pv"
  ${If} $0 == ""
  ${OrIf} $0 == "0.0.0.0"
    ReadRegStr $0 HKCU "Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" "pv"
  ${EndIf}
  ${If} $0 == ""
  ${OrIf} $0 == "0.0.0.0"
    MessageBox MB_YESNO|MB_ICONEXCLAMATION "Для работы ЫР ТАЙМАШ нужен компонент Microsoft Edge WebView2 Runtime, а он не найден на этом компьютере.$\r$\n$\r$\nОткрыть страницу загрузки Microsoft? Установите «Evergreen Bootstrapper» и затем запустите ЫР ТАЙМАШ." IDNO +2
      ExecShell "open" "https://developer.microsoft.com/microsoft-edge/webview2/"
  ${EndIf}
FunctionEnd

Section "ЫР ТАЙМАШ" SecMain
  SectionIn RO
  SetShellVarContext all
  ; Убрать прошлую версию под названием RTMash, если она стоит
  ReadRegStr $1 HKLM "Software\RTMash" "InstallDir"
  ${If} $1 != ""
    Delete "$DESKTOP\RTMash.lnk"
    Delete "$SMPROGRAMS\RTMash\RTMash.lnk"
    Delete "$SMPROGRAMS\RTMash\Удалить RTMash.lnk"
    RMDir  "$SMPROGRAMS\RTMash"
    Delete "$1\RTMash.exe"
    Delete "$1\WebView2Loader.dll"
    Delete "$1\icon.ico"
    Delete "$1\Uninstall.exe"
    RMDir  "$1"
    DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\RTMash"
    DeleteRegKey HKLM "Software\RTMash"
  ${EndIf}
  SetOutPath "$INSTDIR"
  File "${STAGE}\${APPEXE}"
  File "${STAGE}\WebView2Loader.dll"
  File "${STAGE}\icon.ico"

  WriteUninstaller "$INSTDIR\Uninstall.exe"

  CreateDirectory "$SMPROGRAMS\${APPNAME}"
  CreateShortCut "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk" "$INSTDIR\${APPEXE}" "" "$INSTDIR\icon.ico" 0
  CreateShortCut "$SMPROGRAMS\${APPNAME}\Удалить ЫР ТАЙМАШ.lnk" "$INSTDIR\Uninstall.exe" "" "$INSTDIR\icon.ico" 0
  CreateShortCut "$DESKTOP\${APPNAME}.lnk" "$INSTDIR\${APPEXE}" "" "$INSTDIR\icon.ico" 0

  WriteRegStr HKLM "${REGKEY}" "InstallDir" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayName" "${APPNAME}"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNINSTKEY}" "Publisher" "${COMPANY}"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayIcon" "$INSTDIR\icon.ico"
  WriteRegStr HKLM "${UNINSTKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKLM "${UNINSTKEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKLM "${UNINSTKEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINSTKEY}" "NoRepair" 1
  WriteRegDWORD HKLM "${UNINSTKEY}" "EstimatedSize" 9000

  Call CheckWebView2
SectionEnd

Function un.onInit
  SetRegView 64
FunctionEnd

Section "Uninstall"
  SetShellVarContext all
  Delete "$DESKTOP\${APPNAME}.lnk"
  Delete "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk"
  Delete "$SMPROGRAMS\${APPNAME}\Удалить ЫР ТАЙМАШ.lnk"
  RMDir  "$SMPROGRAMS\${APPNAME}"
  Delete "$INSTDIR\${APPEXE}"
  Delete "$INSTDIR\WebView2Loader.dll"
  Delete "$INSTDIR\icon.ico"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir  "$INSTDIR"
  DeleteRegKey HKLM "${UNINSTKEY}"
  DeleteRegKey HKLM "${REGKEY}"
  ; Загруженная музыка и настройки (папка %LOCALAPPDATA%\kg.rtmash.game) не удаляются,
  ; чтобы при переустановке всё сохранилось.
SectionEnd
