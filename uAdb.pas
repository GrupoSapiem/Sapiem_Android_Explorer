unit uAdb;

interface

uses
  System.Classes,
  System.SysUtils,
  System.SyncObjs,
  uAppTypes;

type
  TAdbDevice = record
    Serial: string;
    State: string;
    Model: string;
  end;

  TAdb = class
  private
    class var FLastError: string;
    class procedure SetError(const AValue: string); static;
    class function LooksLikeError(const AOutput: string): Boolean; static;
  public
    class property LastError: string read FLastError;
    class function ExePath: string;
    class function Exists: Boolean;
    class function QuoteShell(const AValue: string): string;
    class function Run(const AArgs: TArray<string>; ACancelEvent: TEvent; ATimeoutMS: Integer;
      out AOutput: string): Boolean;
    class function RunOnDevice(const ASerial: string; const AArgs: TArray<string>;
      ACancelEvent: TEvent; ATimeoutMS: Integer; out AOutput: string): Boolean;
    class function Devices(out ADevices: TArray<TAdbDevice>; ACancelEvent: TEvent = nil): Boolean;
    class function FirstDevice(out ASerial: string): Boolean;
    class function ListDirectory(const ASerial, APath: string; out AItems: TFileItemArray;
      ACancelEvent: TEvent): Boolean;
    class function MakeDirectory(const ASerial, APath: string; ACancelEvent: TEvent): Boolean;
    class function CopyToLocal(const ASerial, ARemote, ALocal: string; ACancelEvent: TEvent): Boolean;
    class function CopyFromLocal(const ASerial, ALocal, ARemote: string; ACancelEvent: TEvent): Boolean;
    class function CopyOnDevice(const ASerial, ASource, ATarget: string; AIsFolder: Boolean;
      ACancelEvent: TEvent): Boolean;
    class function DeleteItem(const ASerial, APath: string; AIsFolder: Boolean;
      ACancelEvent: TEvent): Boolean;
  end;

implementation

uses
  System.IOUtils,
  uProcessRunner;

function IsIsoDateToken(const AValue: string): Boolean;
var
  Code: Integer;
begin
  Result := (Length(AValue) = 10) and (AValue[5] = '-') and (AValue[8] = '-') and
    TryStrToInt(Copy(AValue, 1, 4), Code) and TryStrToInt(Copy(AValue, 6, 2), Code) and
    TryStrToInt(Copy(AValue, 9, 2), Code);
end;

function IsoFormatSettings: TFormatSettings;
begin
  Result := TFormatSettings.Create;
  Result.DateSeparator := '-';
  Result.ShortDateFormat := 'yyyy-mm-dd';
  Result.TimeSeparator := ':';
  Result.ShortTimeFormat := 'HH:nn';
  Result.LongTimeFormat := 'HH:nn:ss';
end;

class procedure TAdb.SetError(const AValue: string);
begin
  FLastError := AValue;
end;

class function TAdb.LooksLikeError(const AOutput: string): Boolean;
var
  S: string;
begin
  S := LowerCase(AOutput);
  Result := (Pos('adb: error:', S) > 0) or (Pos('error: ', S) > 0) or
    (Pos('permission denied', S) > 0) or (Pos('no such file or directory', S) > 0) or
    (Pos('not found', S) > 0) or (Pos('failed to ', S) > 0);
end;

class function TAdb.ExePath: string;
var
  AppDir, Candidate, PathVar, Part: string;
  Paths: TStringList;
  I: Integer;
begin
  AppDir := TPath.GetDirectoryName(ParamStr(0));
  Candidate := TPath.Combine(AppDir, 'adb.exe');
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Candidate := TPath.Combine(AppDir, 'adb');
  if TFile.Exists(Candidate) then
    Exit(Candidate);
  Paths := TStringList.Create;
  try
    Paths.StrictDelimiter := True;
    Paths.Delimiter := ';';
    PathVar := GetEnvironmentVariable('PATH');
    Paths.DelimitedText := PathVar;
    for I := 0 to Paths.Count - 1 do
    begin
      Part := Trim(Paths[I]);
      if Part = '' then
        Continue;
      Candidate := TPath.Combine(Part, 'adb.exe');
      if TFile.Exists(Candidate) then
        Exit(Candidate);
    end;
  finally
    Paths.Free;
  end;
  Result := TPath.Combine(AppDir, 'adb.exe');
end;

class function TAdb.Exists: Boolean;
begin
  Result := TFile.Exists(ExePath);
end;

class function TAdb.QuoteShell(const AValue: string): string;
begin
  Result := '''' + StringReplace(AValue, '''', '''\''''', [rfReplaceAll]) + '''';
end;

class function TAdb.Run(const AArgs: TArray<string>; ACancelEvent: TEvent; ATimeoutMS: Integer;
  out AOutput: string): Boolean;
var
  R: TProcessResult;
  Exe: string;
begin
  SetError('');
  AOutput := '';
  Exe := ExePath;
  if not TFile.Exists(Exe) then
  begin
    SetError('adb.exe not found in the application folder.');
    Exit(False);
  end;
  if not TProcessRunner.Execute(Exe, AArgs, TPath.GetDirectoryName(Exe), ACancelEvent, ATimeoutMS, R) then
  begin
    if R.Cancelled then
      SetError('Operation cancelled.')
    else if R.TimedOut then
      SetError('ADB command timed out.')
    else if not R.Executed then
      SetError(R.Output)
    else
      SetError(Trim(R.Output));
    AOutput := R.Output;
    Exit(False);
  end;
  AOutput := R.Output;
  if LooksLikeError(AOutput) then
  begin
    SetError(Trim(AOutput));
    Exit(False);
  end;
  Result := True;
end;

class function TAdb.RunOnDevice(const ASerial: string; const AArgs: TArray<string>;
  ACancelEvent: TEvent; ATimeoutMS: Integer; out AOutput: string): Boolean;
var
  FullArgs: TArray<string>;
  I: Integer;
begin
  SetLength(FullArgs, Length(AArgs) + 2);
  FullArgs[0] := '-s';
  FullArgs[1] := ASerial;
  for I := 0 to High(AArgs) do
    FullArgs[I + 2] := AArgs[I];
  Result := Run(FullArgs, ACancelEvent, ATimeoutMS, AOutput);
end;

class function TAdb.Devices(out ADevices: TArray<TAdbDevice>; ACancelEvent: TEvent): Boolean;
var
  Output, Line: string;
  Lines: TStringList;
  Parts: TStringList;
  I, J: Integer;
  Device: TAdbDevice;
begin
  SetLength(ADevices, 0);
  if not Run(['devices', '-l'], ACancelEvent, 15000, Output) then
    Exit(False);
  Lines := TStringList.Create;
  Parts := TStringList.Create;
  try
    Lines.Text := Output;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if (Line = '') or (Pos('List of devices', Line) = 1) then
        Continue;
      Line := StringReplace(Line, #9, ' ', [rfReplaceAll]);
      Parts.Clear;
      Parts.StrictDelimiter := True;
      Parts.Delimiter := ' ';
      Parts.DelimitedText := Line;
      for J := Parts.Count - 1 downto 0 do
        if Trim(Parts[J]) = '' then
          Parts.Delete(J);
      if Parts.Count = 0 then
        Continue;
      Device.Serial := Trim(Parts[0]);
      Device.State := '';
      Device.Model := '';
      if Parts.Count > 1 then
        Device.State := Trim(Parts[1]);
      if Pos('model:', Line) > 0 then
      begin
        J := Pos('model:', Line) + 6;
        Device.Model := Copy(Line, J, Pos(' ', Copy(Line, J, MaxInt)) - 1);
      end;
      if Device.State = 'device' then
      begin
        SetLength(ADevices, Length(ADevices) + 1);
        ADevices[High(ADevices)] := Device;
      end;
    end;
  finally
    Lines.Free;
    Parts.Free;
  end;
  Result := True;
end;

class function TAdb.FirstDevice(out ASerial: string): Boolean;
var
  DeviceList: TArray<TAdbDevice>;
begin
  ASerial := '';
  Result := TAdb.Devices(DeviceList) and (Length(DeviceList) > 0);
  if Result then
    ASerial := DeviceList[0].Serial;
end;

class function TAdb.ListDirectory(const ASerial, APath: string; out AItems: TFileItemArray;
  ACancelEvent: TEvent): Boolean;
var
  Output, Line, NameText, RemotePath: string;
  Args: TArray<string>;
  Lines, Tokens: TStringList;
  I, K, DateIndex, FirstName, P, TokenStart: Integer;
  Item: TFileItem;
  SizeValue: Int64;
  D: TDateTime;
  Fmt: TFormatSettings;
begin
  SetLength(AItems, 0);
  RemotePath := NormalizeAndroidPath(APath);
  if (RemotePath = '') or (RemotePath[Length(RemotePath)] <> '/') then
    RemotePath := RemotePath + '/';
  Args := ['shell', 'ls', '-la', QuoteShell(RemotePath)];
  if not RunOnDevice(ASerial, Args, ACancelEvent, 60000, Output) then
    Exit(False);
  Fmt := IsoFormatSettings;
  Lines := TStringList.Create;
  Tokens := TStringList.Create;
  try
    Lines.Text := Output;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := TrimRight(Lines[I]);
      try
        if (Line = '') or (Pos('total ', Line) = 1) or (Line = '.') or (Line = '..') then
          Continue;
        Tokens.Clear;
        P := 1;
        while P <= Length(Line) do
        begin
          while (P <= Length(Line)) and (Line[P] <= ' ') do
            Inc(P);
          if P > Length(Line) then
            Break;
          TokenStart := P;
          while (P <= Length(Line)) and (Line[P] > ' ') do
            Inc(P);
          Tokens.Add(Copy(Line, TokenStart, P - TokenStart));
        end;
        if Tokens.Count < 2 then
          Continue;
        DateIndex := -1;
        for K := 1 to Tokens.Count - 1 do
          if IsIsoDateToken(Tokens[K]) then
          begin
            DateIndex := K;
            Break;
          end;
        if DateIndex <= 0 then
          Continue;
        Item.IsFolder := Pos('d', Tokens[0]) = 1;
        SizeValue := 0;
        TryStrToInt64(Tokens[DateIndex - 1], SizeValue);
        D := 0;
        if (DateIndex + 1 < Tokens.Count) and (Pos(':', Tokens[DateIndex + 1]) > 0) then
        begin
          TryStrToDateTime(Tokens[DateIndex] + ' ' + Tokens[DateIndex + 1], D, Fmt);
          FirstName := DateIndex + 2;
        end
        else
        begin
          TryStrToDateTime(Tokens[DateIndex], D, Fmt);
          FirstName := DateIndex + 1;
        end;
        if FirstName >= Tokens.Count then
          Continue;
        NameText := '';
        for K := FirstName to Tokens.Count - 1 do
        begin
          if NameText <> '' then
            NameText := NameText + ' ';
          NameText := NameText + Tokens[K];
        end;
        if (NameText = '') or (NameText = '.') or (NameText = '..') then
          Continue;
        Item.Name := NameText;
        Item.FullPath := CombineAndroidPath(APath, NameText);
        Item.IsParent := False;
        Item.Size := SizeValue;
        Item.Modified := D;
        Item.IconKey := FileIconKey(NameText, Item.IsFolder);
        Item.Selected := False;
        SetLength(AItems, Length(AItems) + 1);
        AItems[High(AItems)] := Item;
      except
      end;
    end;
  finally
    Lines.Free;
    Tokens.Free;
  end;
  Result := True;
end;

class function TAdb.MakeDirectory(const ASerial, APath: string; ACancelEvent: TEvent): Boolean;
var
  Output: string;
begin
  Result := RunOnDevice(ASerial, ['shell', 'mkdir', '-p', QuoteShell(NormalizeAndroidPath(APath))],
    ACancelEvent, 30000, Output);
end;

class function TAdb.CopyToLocal(const ASerial, ARemote, ALocal: string; ACancelEvent: TEvent): Boolean;
var
  Output: string;
begin
  TDirectory.CreateDirectory(TPath.GetDirectoryName(ALocal));
  Result := RunOnDevice(ASerial, ['pull', ARemote, ALocal], ACancelEvent, 0, Output);
end;

class function TAdb.CopyFromLocal(const ASerial, ALocal, ARemote: string; ACancelEvent: TEvent): Boolean;
var
  Output: string;
begin
  Result := MakeDirectory(ASerial, ParentAndroidPath(ARemote), ACancelEvent);
  if not Result then
    Exit;
  Result := RunOnDevice(ASerial, ['push', ALocal, ARemote], ACancelEvent, 0, Output);
end;

class function TAdb.CopyOnDevice(const ASerial, ASource, ATarget: string; AIsFolder: Boolean;
  ACancelEvent: TEvent): Boolean;
var
  Output: string;
  CopyArg: string;
begin
  if AIsFolder then
    CopyArg := 'cp -r'
  else
    CopyArg := 'cp';
  Result := MakeDirectory(ASerial, ParentAndroidPath(ATarget), ACancelEvent);
  if not Result then
    Exit;
  Result := RunOnDevice(ASerial, ['shell', CopyArg, QuoteShell(ASource), QuoteShell(ATarget)],
    ACancelEvent, 0, Output);
end;

class function TAdb.DeleteItem(const ASerial, APath: string; AIsFolder: Boolean;
  ACancelEvent: TEvent): Boolean;
var
  Output, Cmd: string;
begin
  if AIsFolder then
    Cmd := 'rm -rf'
  else
    Cmd := 'rm -f';
  Result := RunOnDevice(ASerial, ['shell', Cmd, QuoteShell(APath)], ACancelEvent, 30000, Output);
end;

end.
