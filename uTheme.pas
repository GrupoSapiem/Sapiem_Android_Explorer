unit uTheme;

interface

uses
  System.SysUtils;

type
  TThemeManager = class
  public
    class function Apply(AIndex: Integer): Boolean;
    class function Name(AIndex: Integer): string;
  end;

implementation

uses
  System.IOUtils,
  Winapi.Windows,
  FMX.Styles,
  FMX.Types;

class function TThemeManager.Name(AIndex: Integer): string;
begin
  case AIndex of
    1: Result := 'Dark';
  else
    Result := 'Light';
  end;
end;

function TryEmbeddedStyle(const AResourceName: string): Boolean;
var
  StyleObject: TFmxObject;
begin
  Result := False;
  try
    StyleObject := TStyleStreaming.LoadFromResource(HInstance, AResourceName, RT_RCDATA);
    if StyleObject <> nil then
    begin
      TStyleManager.SetStyle(StyleObject);
      Result := True;
    end;
  except
    Result := False;
  end;
end;

class function TThemeManager.Apply(AIndex: Integer): Boolean;
var
  FileName, StyleName, ResourceName: string;
begin
  FileName := Name(AIndex) + '.style';
  FileName := TPath.Combine(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), 'Styles'), FileName);
  if TFile.Exists(FileName) then
  begin
    Result := TStyleManager.SetStyleFromFile(FileName);
    if Result then
      Exit;
  end;
  case AIndex of
    1: ResourceName := 'DARKSTYLE';
  else
    ResourceName := 'LIGHTSTYLE';
  end;
  if TryEmbeddedStyle(ResourceName) then
    Exit(True);
  case AIndex of
    1: StyleName := 'Dark';
  else
    StyleName := 'Windows';
  end;
  Result := TStyleManager.TrySetStyleFromResource(StyleName);
  if not Result then
    Result := TStyleManager.TrySetStyleFromResource('Windows');
end;

end.
