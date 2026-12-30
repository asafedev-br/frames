; Instalador do Frames para Windows (Inno Setup 6). Instala só para o usuário,
; sem pedir administrador. Compilar depois de: flutter build windows --release
;   ISCC.exe installer\frames.iss

[Setup]
AppId={{7E0B6F52-9C1D-4B7A-9E55-3F2A8C41D6B0}
AppName=Frames
AppVersion=1.1.0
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

; Miniatura: o Explorer mostra a capa no lugar do ícone do Frames.
Root: HKA; Subkey: "Software\Classes\CLSID\{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; ValueType: string; ValueData: "Capa do Frames"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\CLSID\{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}\InprocServer32"; ValueType: string; ValueData: "{app}\frames_miniatura.dll"
Root: HKA; Subkey: "Software\Classes\CLSID\{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}\InprocServer32"; ValueType: string; ValueName: "ThreadingModel"; ValueData: "Apartment"
Root: HKA; Subkey: "Software\Classes\.cbz\ShellEx\{{e357fccd-a995-4576-b01f-234630154e96}"; ValueType: string; ValueData: "{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\.cbr\ShellEx\{{e357fccd-a995-4576-b01f-234630154e96}"; ValueType: string; ValueData: "{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\.cb7\ShellEx\{{e357fccd-a995-4576-b01f-234630154e96}"; ValueType: string; ValueData: "{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\.cbt\ShellEx\{{e357fccd-a995-4576-b01f-234630154e96}"; ValueType: string; ValueData: "{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Frames.Quadrinho\ShellEx\{{e357fccd-a995-4576-b01f-234630154e96}"; ValueType: string; ValueData: "{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\frames.exe\ShellEx\{{e357fccd-a995-4576-b01f-234630154e96}"; ValueType: string; ValueData: "{{6C1F6E0A-3B8D-4E57-A2C4-9D0F5B7E21A8}"; Flags: uninsdeletekey
; Sem o selo do Frames por cima da capa.
Root: HKA; Subkey: "Software\Classes\Frames.Quadrinho"; ValueType: string; ValueName: "TypeOverlay"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Applications\frames.exe"; ValueType: string; ValueName: "TypeOverlay"; ValueData: ""

[Run]
Filename: "{app}\frames.exe"; Description: "{cm:LaunchProgram,Frames}"; Flags: nowait postinstall skipifsilent
; Atualização pedida dentro do app: reabre no fim.
Filename: "{app}\frames.exe"; Flags: nowait; Check: Reabrir

[Code]
function Reabrir: Boolean;
begin
  Result := ExpandConstant('{param:REINICIAR|0}') = '1';
end;
