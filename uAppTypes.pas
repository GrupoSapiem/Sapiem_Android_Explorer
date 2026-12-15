unit uAppTypes;

interface

uses
  System.SysUtils;

type
  TExplorerSide = (esAndroid, esLocal);

  TFileItem = record
    Name: string;
    FullPath: string;
    IsFolder: Boolean;
    IsParent: Boolean;
    Size: Int64;
    Modified: TDateTime;
    IconKey: string;
    Selected: Boolean;
  end;

  TFileItemArray = TArray<TFileItem>;

  TSortColumn = (scNone, scName, scSize, scDate);

  TSortDirection = (sdAscending, sdDescending);

  TCopyMode = (cmCopy, cmMove);

  EOperationCancelled = class(Exception);

var
  AppShuttingDown: Boolean;

function SideName(ASide: TExplorerSide): string;
function FormatSize(ASize: Int64): string;
function NormalizeAndroidPath(const APath: string): string;
function NormalizeLocalPath(const APath: string): string;
function ParentAndroidPath(const APath: string): string;
function ParentLocalPath(const APath: string): string;
function CombineAndroidPath(const APath, AName: string): string;
function IsSameOrChildPath(const AParent, AChild: string; ASide: TExplorerSide): Boolean;
function FileIconKey(const AName: string; AIsFolder: Boolean): string;

implementation

uses
  System.IOUtils;

function SideName(ASide: TExplorerSide): string;
begin
  case ASide of
    esAndroid: Result := 'Android';
  else
    Result := 'PC';
  end;
end;

function FormatSize(ASize: Int64): string;
const
  Units: array[0..4] of string = ('B', 'KB', 'MB', 'GB', 'TB');
var
  I: Integer;
  Value: Double;
begin
  if ASize < 0 then
    Exit('');
  Value := ASize;
  I := 0;
  while (Value >= 1024) and (I < High(Units)) do
  begin
    Value := Value / 1024;
    Inc(I);
  end;
  if I = 0 then
    Result := FormatFloat('0', Value) + ' ' + Units[I]
  else if Value < 10 then
    Result := FormatFloat('0.00', Value) + ' ' + Units[I]
  else if Value < 100 then
    Result := FormatFloat('0.0', Value) + ' ' + Units[I]
  else
    Result := FormatFloat('0', Value) + ' ' + Units[I];
end;

function NormalizeAndroidPath(const APath: string): string;
var
  S: string;
begin
  S := Trim(APath);
  S := StringReplace(S, '\', '/', [rfReplaceAll]);
  while Pos('//', S) > 0 do
    S := StringReplace(S, '//', '/', [rfReplaceAll]);
  if S = '' then
    S := '/sdcard';
  if S[1] <> '/' then
    S := '/' + S;
  if (Length(S) > 1) and (S[Length(S)] = '/') then
    Delete(S, Length(S), 1);
  Result := S;
end;

function NormalizeLocalPath(const APath: string): string;
var
  S: string;
begin
  S := Trim(APath);
  if S = '' then
    Exit(TPath.GetDocumentsPath);
  S := TPath.GetFullPath(S);
  if (Length(S) > 3) and (S[Length(S)] = '\') then
    Delete(S, Length(S), 1);
  Result := S;
end;

function ParentAndroidPath(const APath: string): string;
var
  S: string;
  P: Integer;
begin
  S := NormalizeAndroidPath(APath);
  if S = '/' then
    Exit('/');
  P := LastDelimiter('/', S);
  if P <= 1 then
    Exit('/');
  Result := Copy(S, 1, P - 1);
end;

function ParentLocalPath(const APath: string): string;
var
  S, P: string;
begin
  S := NormalizeLocalPath(APath);
  P := TPath.GetDirectoryName(S);
  if P = '' then
    Exit(S);
  Result := P;
end;

function CombineAndroidPath(const APath, AName: string): string;
begin
  Result := NormalizeAndroidPath(APath) + '/' + AName;
end;

function IsSameOrChildPath(const AParent, AChild: string; ASide: TExplorerSide): Boolean;
var
  P, C: string;
begin
  if ASide = esAndroid then
  begin
    P := NormalizeAndroidPath(AParent);
    C := NormalizeAndroidPath(AChild);
    if P = '/' then
      Result := True
    else
      Result := (C = P) or (Pos(P + '/', C) = 1);
  end
  else
  begin
    P := IncludeTrailingPathDelimiter(NormalizeLocalPath(AParent));
    C := IncludeTrailingPathDelimiter(NormalizeLocalPath(AChild));
    Result := SameText(C, P) or (Pos(P, C) = 1);
  end;
end;

function FileIconKey(const AName: string; AIsFolder: Boolean): string;
var
  Ext: string;
begin
  if AIsFolder then
    Exit('<folder>');
  Ext := LowerCase(ExtractFileExt(AName));
  if Ext = '' then
    Ext := '<file>';
  Result := Ext;
end;

initialization
  AppShuttingDown := False;

end.
