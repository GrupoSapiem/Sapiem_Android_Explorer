unit uLogger;

interface

uses
  System.SysUtils;

type
  TLogLevel = (llDebug, llInfo, llWarning, llError);

procedure Log(const AMessage: string; ALevel: TLogLevel = llInfo);
function LogFileName: string;
function LogEnabled: Boolean;
procedure SetLogEnabled(AEnabled: Boolean);
procedure ClearLog;
function ReadLogTail(AMaxChars: Integer = 200000): string;

implementation

uses
  System.Classes,
  System.IOUtils,
  System.SyncObjs;

var
  GEnabled: Boolean = True;
  GCrit: TCriticalSection;

function LogDirectory: string;
var
  D: string;
begin
  D := TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), 'Logs');
  try
    TDirectory.CreateDirectory(D);
    if TDirectory.Exists(D) then
      Exit(D);
  except
  end;
  D := TPath.Combine(TPath.Combine(TPath.GetHomePath, 'Sapiem Android Explorer'), 'Logs');
  TDirectory.CreateDirectory(D);
  Result := D;
end;

function LogFileName: string;
begin
  Result := TPath.Combine(LogDirectory, 'SapiemAndroidExplorer_' + FormatDateTime('yyyymmdd', Date) + '.log');
end;

function LevelText(ALevel: TLogLevel): string;
begin
  case ALevel of
    llDebug: Result := 'DEBUG';
    llWarning: Result := 'WARN';
    llError: Result := 'ERROR';
  else
    Result := 'INFO';
  end;
end;

procedure Log(const AMessage: string; ALevel: TLogLevel);
var
  Line: string;
begin
  if not GEnabled then
    Exit;
  GCrit.Enter;
  try
    Line := FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now) + ' [' + LevelText(ALevel) + '] ' + AMessage + sLineBreak;
    try
      TFile.AppendAllText(LogFileName, Line, TEncoding.UTF8);
    except
    end;
  finally
    GCrit.Leave;
  end;
end;

function LogEnabled: Boolean;
begin
  Result := GEnabled;
end;

procedure SetLogEnabled(AEnabled: Boolean);
begin
  GEnabled := AEnabled;
end;

procedure ClearLog;
begin
  GCrit.Enter;
  try
    try
      TFile.WriteAllText(LogFileName, '', TEncoding.UTF8);
    except
    end;
  finally
    GCrit.Leave;
  end;
end;

function ReadLogTail(AMaxChars: Integer): string;
var
  S: string;
begin
  Result := '';
  GCrit.Enter;
  try
    try
      if not TFile.Exists(LogFileName) then
        Exit;
      S := TFile.ReadAllText(LogFileName, TEncoding.UTF8);
      if Length(S) > AMaxChars then
        S := Copy(S, Length(S) - AMaxChars + 1, AMaxChars);
      Result := S;
    except
    end;
  finally
    GCrit.Leave;
  end;
end;

initialization
  GCrit := TCriticalSection.Create;

finalization
  GCrit.Free;

end.
