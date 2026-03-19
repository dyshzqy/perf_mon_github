[Setup]
AppName=Perf Monitor
AppVersion=1.0.0
DefaultDirName={commonpf}\Perf Monitor
DefaultGroupName=Perf Monitor
OutputDir=.
OutputBaseFilename=PerfMonitorSetup
Compression=lzma
SolidCompression=yes

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{group}\Perf Monitor"; Filename: "{app}\perf_mon_github.exe"
Name: "{commondesktop}\Perf Monitor"; Filename: "{app}\perf_mon_github.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop icon"; GroupDescription: "Additional icons:"; Flags: unchecked

[Run]
Filename: "{app}\perf_mon_github.exe"; Description: "Launch Perf Monitor"; Flags: nowait postinstall skipifsilent