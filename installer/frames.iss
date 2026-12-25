; Instalador do Frames para Windows (Inno Setup 6). Instala só para o usuário,
; sem pedir administrador. Compilar depois de: flutter build windows --release
;   ISCC.exe installer\frames.iss

[Setup]
AppId={{7E0B6F52-9C1D-4B7A-9E55-3F2A8C41D6B0}
AppName=Frames
AppVersion=1.0.0
DefaultDirName={localappdata}\Programs\Frames
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\instalador
OutputBaseFilename=frames-instalar
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\frames.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ChangesAssociations=yes
CloseApplications=yes

[Languages]
Name: "pt"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Bibliotecas do Visual C++, para PCs que não as têm.
Source: "{sys}\msvcp140.dll"; DestDir: "{app}"; Flags: external
Source: "{sys}\vcruntime140.dll"; DestDir: "{app}"; Flags: external
Source: "{sys}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: external

[Icons]
Name: "{autoprograms}\Frames"; Filename: "{app}\frames.exe"
Name: "{autodesktop}\Frames"; Filename: "{app}\frames.exe"; Tasks: desktopicon

[Registry]
; Aparece em "Abrir com" sem tomar o lugar do programa padrão de ninguém.
Root: HKA; Subkey: "Software\Classes\Frames.Quadrinho"; ValueType: string; ValueData: "Quadrinho"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Frames.Quadrinho\DefaultIcon"; ValueType: string; ValueData: "{app}\frames.exe,0"
Root: HKA; Subkey: "Software\Classes\Frames.Quadrinho\shell\open\command"; ValueType: string; ValueData: """{app}\frames.exe"" ""%1"""
Root: HKA; Subkey: "Software\Classes\.cbz\OpenWithProgids"; ValueType: string; ValueName: "Frames.Quadrinho"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.cbr\OpenWithProgids"; ValueType: string; ValueName: "Frames.Quadrinho"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.cb7\OpenWithProgids"; ValueType: string; ValueName: "Frames.Quadrinho"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.cbt\OpenWithProgids"; ValueType: string; ValueName: "Frames.Quadrinho"; ValueData: ""; Flags: uninsdeletevalue

[Run]
Filename: "{app}\frames.exe"; Description: "{cm:LaunchProgram,Frames}"; Flags: nowait postinstall skipifsilent
; Atualização pedida dentro do app: reabre no fim.
Filename: "{app}\frames.exe"; Flags: nowait; Check: Reabrir

[Code]
function Reabrir: Boolean;
begin
  Result := ExpandConstant('{param:REINICIAR|0}') = '1';
end;
