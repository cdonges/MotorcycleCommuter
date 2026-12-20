!include "MUI2.nsh"

Name "Motorcycle Commuter"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Motorcycle Commuter"
InstallDirRegKey HKCU "Software\Motorcycle Commuter" "InstallDir"
RequestExecutionLevel user

!define MUI_ABORTWARNING

!insertmacro MUI_PAGE_LICENSE "${SOURCEDIR}\licences\LICENSE.txt"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Motorcycle Commuter"
  SetOutPath "$INSTDIR"
  File /r "${SOURCEDIR}\*.*"

  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Motorcycle Commuter" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter" \
    "DisplayName" "Motorcycle Commuter"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter" \
    "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter" \
    "DisplayIcon" "$INSTDIR\MotorcycleCommuter.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter" \
    "Publisher" "cdonges"
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter" \
    "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter" \
    "NoRepair" 1

  CreateDirectory "$SMPROGRAMS\Motorcycle Commuter"
  CreateShortCut "$SMPROGRAMS\Motorcycle Commuter\Motorcycle Commuter.lnk" "$INSTDIR\MotorcycleCommuter.exe"
  CreateShortCut "$SMPROGRAMS\Motorcycle Commuter\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\Motorcycle Commuter\Motorcycle Commuter.lnk"
  Delete "$SMPROGRAMS\Motorcycle Commuter\Uninstall.lnk"
  RMDir "$SMPROGRAMS\Motorcycle Commuter"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MotorcycleCommuter"
  DeleteRegKey HKCU "Software\Motorcycle Commuter"
SectionEnd
