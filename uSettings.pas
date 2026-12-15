unit uSettings;

interface

uses
  System.Classes,
  System.SysUtils,
  uAppTypes;

type
  TAppSettings = class
  private
    FAndroidBookmarks: TStringList;
    FLocalBookmarks: TStringList;
  public
    AndroidPath: string;
    LocalPath: string;
    AndroidSerial: string;
    ThemeIndex: Integer;
    LogEnabled: Boolean;
    AndroidSortColumn: TSortColumn;
    AndroidSortDescending: Boolean;
    LocalSortColumn: TSortColumn;
    LocalSortDescending: Boolean;
    constructor Create;
    destructor Destroy; override;
    property AndroidBookmarks: TStringList read FAndroidBookmarks;
    property LocalBookmarks: TStringList read FLocalBookmarks;
    procedure SetDefaults;
  end;

var
  AppSettings: TAppSettings;

procedure LoadAppSettings;
procedure SaveAppSettings;
function SettingsFileName: string;

implementation

uses
  System.IniFiles,
  System.IOUtils;

function SettingsDirectory: string;
begin
  Result := TPath.Combine(TPath.GetHomePath, 'Sapiem Android Explorer');
  TDirectory.CreateDirectory(Result);
end;

function SettingsFileName: string;
begin
  Result := TPath.Combine(SettingsDirectory, 'Settings.ini');
end;

constructor TAppSettings.Create;
begin
  inherited Create;
  FAndroidBookmarks := TStringList.Create;
  FLocalBookmarks := TStringList.Create;
  SetDefaults;
end;

destructor TAppSettings.Destroy;
begin
  FAndroidBookmarks.Free;
  FLocalBookmarks.Free;
  inherited Destroy;
end;

procedure TAppSettings.SetDefaults;
begin
  AndroidPath := '/sdcard';
  LocalPath := TPath.GetDocumentsPath;
  AndroidSerial := '';
  ThemeIndex := 1;
  LogEnabled := True;
  AndroidSortColumn := scName;
  AndroidSortDescending := False;
  LocalSortColumn := scName;
  LocalSortDescending := False;
end;

function SortColumnToText(AColumn: TSortColumn): string;
begin
  case AColumn of
    scName: Result := 'name';
    scSize: Result := 'size';
    scDate: Result := 'date';
  else
    Result := 'none';
  end;
end;

function TextToSortColumn(const AText: string): TSortColumn;
var
  S: string;
begin
  S := LowerCase(AText);
  if S = 'size' then
    Result := scSize
  else if S = 'date' then
    Result := scDate
  else if S = 'name' then
    Result := scName
  else
    Result := scNone;
end;

procedure LoadAppSettings;
var
  Ini: TMemIniFile;
  Names: TStringList;
  I: Integer;
  ThemeValue: Integer;
  Value: string;
begin
  if AppSettings = nil then
    AppSettings := TAppSettings.Create;
  AppSettings.SetDefaults;
  Ini := TMemIniFile.Create(SettingsFileName, TEncoding.UTF8);
  try
    AppSettings.AndroidPath := Ini.ReadString('Paths', 'Android', AppSettings.AndroidPath);
    AppSettings.LocalPath := Ini.ReadString('Paths', 'Local', AppSettings.LocalPath);
    AppSettings.AndroidSerial := Ini.ReadString('Device', 'Serial', '');
    if (AppSettings.AndroidPath = '') or (AppSettings.AndroidPath[1] <> '/') then
      AppSettings.AndroidPath := '/sdcard';
    if (AppSettings.LocalPath = '') or not TDirectory.Exists(AppSettings.LocalPath) then
      AppSettings.LocalPath := TPath.GetDocumentsPath;
    if Ini.ReadBool('Interface', 'ThemeInitialized', False) then
    begin
      ThemeValue := Ini.ReadInteger('Interface', 'Theme', 1);
      case ThemeValue of
        0: AppSettings.ThemeIndex := 0;
        1, 2: AppSettings.ThemeIndex := 1;
      else
        AppSettings.ThemeIndex := 1;
      end;
    end
    else
      AppSettings.ThemeIndex := 1;
    AppSettings.LogEnabled := Ini.ReadBool('Interface', 'Log', AppSettings.LogEnabled);
    AppSettings.AndroidSortColumn := TextToSortColumn(Ini.ReadString('Sort', 'AndroidColumn', 'name'));
    AppSettings.AndroidSortDescending := Ini.ReadBool('Sort', 'AndroidDescending', False);
    AppSettings.LocalSortColumn := TextToSortColumn(Ini.ReadString('Sort', 'LocalColumn', 'name'));
    AppSettings.LocalSortDescending := Ini.ReadBool('Sort', 'LocalDescending', False);
    Names := TStringList.Create;
    try
      AppSettings.AndroidBookmarks.Clear;
      Ini.ReadSection('AndroidBookmarks', Names);
      for I := 0 to Names.Count - 1 do
      begin
        Value := Ini.ReadString('AndroidBookmarks', Names[I], '');
        if Value <> '' then
          AppSettings.AndroidBookmarks.Add(Value);
      end;
      AppSettings.LocalBookmarks.Clear;
      Ini.ReadSection('LocalBookmarks', Names);
      for I := 0 to Names.Count - 1 do
      begin
        Value := Ini.ReadString('LocalBookmarks', Names[I], '');
        if Value <> '' then
          AppSettings.LocalBookmarks.Add(Value);
      end;
    finally
      Names.Free;
    end;
    if AppSettings.AndroidBookmarks.Count = 0 then
    begin
      AppSettings.AndroidBookmarks.Add('/sdcard=Internal storage');
      AppSettings.AndroidBookmarks.Add('/sdcard/Download=Downloads');
      AppSettings.AndroidBookmarks.Add('/sdcard/DCIM=DCIM');
    end;
    if AppSettings.LocalBookmarks.Count = 0 then
    begin
      AppSettings.LocalBookmarks.Add(TPath.GetDocumentsPath + '=Documents');
      AppSettings.LocalBookmarks.Add(TPath.GetDownloadsPath + '=Downloads');
      AppSettings.LocalBookmarks.Add(TPath.GetDesktopPath + '=Desktop');
    end;
  finally
    Ini.Free;
  end;
end;

procedure SaveAppSettings;
var
  Ini: TMemIniFile;
  I: Integer;
begin
  if AppSettings = nil then
    Exit;
  Ini := TMemIniFile.Create(SettingsFileName, TEncoding.UTF8);
  try
    Ini.WriteString('Paths', 'Android', AppSettings.AndroidPath);
    Ini.WriteString('Paths', 'Local', AppSettings.LocalPath);
    Ini.WriteString('Device', 'Serial', AppSettings.AndroidSerial);
    Ini.WriteBool('Interface', 'ThemeInitialized', True);
    Ini.WriteInteger('Interface', 'Theme', AppSettings.ThemeIndex);
    Ini.WriteBool('Interface', 'Log', AppSettings.LogEnabled);
    Ini.WriteString('Sort', 'AndroidColumn', SortColumnToText(AppSettings.AndroidSortColumn));
    Ini.WriteBool('Sort', 'AndroidDescending', AppSettings.AndroidSortDescending);
    Ini.WriteString('Sort', 'LocalColumn', SortColumnToText(AppSettings.LocalSortColumn));
    Ini.WriteBool('Sort', 'LocalDescending', AppSettings.LocalSortDescending);
    Ini.EraseSection('AndroidBookmarks');
    for I := 0 to AppSettings.AndroidBookmarks.Count - 1 do
      Ini.WriteString('AndroidBookmarks', IntToStr(I), AppSettings.AndroidBookmarks[I]);
    Ini.EraseSection('LocalBookmarks');
    for I := 0 to AppSettings.LocalBookmarks.Count - 1 do
      Ini.WriteString('LocalBookmarks', IntToStr(I), AppSettings.LocalBookmarks[I]);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

initialization
  LoadAppSettings;

finalization
  AppSettings.Free;

end.
