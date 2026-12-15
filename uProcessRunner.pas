unit uProcessRunner;

interface

uses
  Winapi.Windows,
  System.Classes,
  System.SysUtils,
  System.SyncObjs;

type
  TProcessResult = record
    Executed: Boolean;
    ExitCode: Integer;
    Cancelled: Boolean;
    TimedOut: Boolean;
    Output: string;
  end;

  TProcessRunner = class
  public
    class function Execute(const AExecutable: string; const AArgs: TArray<string>;
      const AWorkingDir: string; ACancelEvent: TEvent; ATimeoutMS: Integer;
      out AResult: TProcessResult): Boolean;
    class function QuoteArgument(const AValue: string): string;
  end;

implementation

function UTF8ToUnicodeLenient(const ABytes: TBytes): string;
var
  I, N, J, L: Integer;
  B: Byte;
  CodePoint: Cardinal;
  Valid: Boolean;

  function Continuation(AByte: Byte): Boolean;
  begin
    Result := (AByte and $C0) = $80;
  end;

begin
  Result := '';
  L := Length(ABytes);
  I := 0;
  while I < L do
  begin
    B := ABytes[I];
    if B < $80 then
    begin
      Result := Result + Chr(B);
      Inc(I);
      Continue;
    end;
    if (B and $E0) = $C0 then
      N := 2
    else if (B and $F0) = $E0 then
      N := 3
    else if (B and $F8) = $F0 then
      N := 4
    else
    begin
      Result := Result + '?';
      Inc(I);
      Continue;
    end;
    Valid := (I + N <= L);
    if Valid then
      for J := 1 to N - 1 do
        if not Continuation(ABytes[I + J]) then
          Valid := False;
    if not Valid then
    begin
      Result := Result + '?';
      Inc(I);
      Continue;
    end;
    case N of
      2: CodePoint := ((B and $1F) shl 6) or (ABytes[I + 1] and $3F);
      3: CodePoint := ((B and $0F) shl 12) or ((ABytes[I + 1] and $3F) shl 6) or
        (ABytes[I + 2] and $3F);
    else
      CodePoint := ((B and $07) shl 18) or ((ABytes[I + 1] and $3F) shl 12) or
        ((ABytes[I + 2] and $3F) shl 6) or (ABytes[I + 3] and $3F);
    end;
    if (((N = 2) and (CodePoint < $80)) or ((N = 3) and (CodePoint < $800)) or
      ((N = 4) and (CodePoint < $10000)) or ((CodePoint >= $D800) and (CodePoint <= $DFFF)) or
      (CodePoint > $10FFFF)) then
    begin
      Result := Result + '?';
      Inc(I);
      Continue;
    end;
    if CodePoint <= $FFFF then
      Result := Result + WideChar(CodePoint)
    else
    begin
      CodePoint := CodePoint - $10000;
      Result := Result + WideChar($D800 + (CodePoint shr 10)) +
        WideChar($DC00 + (CodePoint and $3FF));
    end;
    Inc(I, N);
  end;
end;

class function TProcessRunner.QuoteArgument(const AValue: string): string;
var
  I, Backslashes: Integer;
  NeedQuote: Boolean;
begin
  NeedQuote := AValue = '';
  for I := 1 to Length(AValue) do
    if (AValue[I] = ' ') or (AValue[I] = #9) or (AValue[I] = '"') then
      NeedQuote := True;
  if not NeedQuote then
    Exit(AValue);
  Result := '"';
  Backslashes := 0;
  for I := 1 to Length(AValue) do
  begin
    case AValue[I] of
      '\': Inc(Backslashes);
      '"':
        begin
          Result := Result + StringOfChar('\', Backslashes * 2 + 1) + '"';
          Backslashes := 0;
        end;
    else
      begin
        if Backslashes > 0 then
        begin
          Result := Result + StringOfChar('\', Backslashes);
          Backslashes := 0;
        end;
        Result := Result + AValue[I];
      end;
    end;
  end;
  if Backslashes > 0 then
    Result := Result + StringOfChar('\', Backslashes * 2);
  Result := Result + '"';
end;

class function TProcessRunner.Execute(const AExecutable: string; const AArgs: TArray<string>;
  const AWorkingDir: string; ACancelEvent: TEvent; ATimeoutMS: Integer;
  out AResult: TProcessResult): Boolean;
var
  Security: TSecurityAttributes;
  StdOutRead, StdOutWrite, StdInRead, StdInWrite: THandle;
  Startup: TStartupInfo;
  ProcessInfo: TProcessInformation;
  CommandLine, ErrorText: string;
  Buffer: array[0..8191] of Byte;
  Stream: TMemoryStream;
  BytesRead, Available, Dummy: DWORD;
  I: Integer;
  WaitResult: DWORD;
  StartTick: Int64;
  ExitCode: DWORD;
  Bytes: TBytes;
begin
  FillChar(AResult, SizeOf(AResult), 0);
  Result := False;
  CommandLine := QuoteArgument(AExecutable);
  for I := 0 to High(AArgs) do
    CommandLine := CommandLine + ' ' + QuoteArgument(AArgs[I]);
  UniqueString(CommandLine);

  FillChar(Security, SizeOf(Security), 0);
  Security.nLength := SizeOf(Security);
  Security.lpSecurityDescriptor := nil;
  Security.bInheritHandle := True;

  StdOutRead := 0;
  StdOutWrite := 0;
  StdInRead := 0;
  StdInWrite := 0;
  if not CreatePipe(StdOutRead, StdOutWrite, @Security, 0) then
    RaiseLastOSError;
  if not CreatePipe(StdInRead, StdInWrite, @Security, 0) then
  begin
    CloseHandle(StdOutRead);
    CloseHandle(StdOutWrite);
    RaiseLastOSError;
  end;
  SetHandleInformation(StdOutRead, HANDLE_FLAG_INHERIT, 0);
  SetHandleInformation(StdInWrite, HANDLE_FLAG_INHERIT, 0);

  FillChar(Startup, SizeOf(Startup), 0);
  Startup.cb := SizeOf(Startup);
  Startup.dwFlags := STARTF_USESHOWWINDOW or STARTF_USESTDHANDLES;
  Startup.wShowWindow := SW_HIDE;
  Startup.hStdOutput := StdOutWrite;
  Startup.hStdError := StdOutWrite;
  Startup.hStdInput := StdInRead;

  FillChar(ProcessInfo, SizeOf(ProcessInfo), 0);
  Stream := nil;
  try
    if not CreateProcess(nil, PChar(CommandLine), nil, nil, True,
      CREATE_NO_WINDOW or CREATE_UNICODE_ENVIRONMENT, nil,
      PChar(AWorkingDir), Startup, ProcessInfo) then
    begin
      ErrorText := SysErrorMessage(GetLastError);
      AResult.Output := ErrorText;
      Exit;
    end;
    AResult.Executed := True;
    CloseHandle(StdOutWrite);
    StdOutWrite := 0;
    CloseHandle(StdInRead);
    StdInRead := 0;
    CloseHandle(StdInWrite);
    StdInWrite := 0;

    Stream := TMemoryStream.Create;
    StartTick := GetTickCount64;
    while True do
    begin
      if (ACancelEvent <> nil) and (ACancelEvent.WaitFor(0) = wrSignaled) then
      begin
        AResult.Cancelled := True;
        TerminateProcess(ProcessInfo.hProcess, 1);
        Break;
      end;
      if (ATimeoutMS > 0) and (Int64(GetTickCount64) - StartTick > ATimeoutMS) then
      begin
        AResult.TimedOut := True;
        TerminateProcess(ProcessInfo.hProcess, 1);
        Break;
      end;

      Available := 0;
      Dummy := 0;
      if PeekNamedPipe(StdOutRead, nil, 0, @Dummy, @Available, nil) and (Available > 0) then
      begin
        if Available > SizeOf(Buffer) then
          Available := SizeOf(Buffer);
        if ReadFile(StdOutRead, Buffer[0], Available, BytesRead, nil) and (BytesRead > 0) then
          Stream.Write(Buffer[0], BytesRead);
      end;

      WaitResult := WaitForSingleObject(ProcessInfo.hProcess, 25);
      if WaitResult = WAIT_OBJECT_0 then
      begin
        repeat
          if (ACancelEvent <> nil) and (ACancelEvent.WaitFor(0) = wrSignaled) then
          begin
            AResult.Cancelled := True;
            TerminateProcess(ProcessInfo.hProcess, 1);
            Break;
          end;
          if (ATimeoutMS > 0) and (Int64(GetTickCount64) - StartTick > ATimeoutMS) then
          begin
            AResult.TimedOut := True;
            TerminateProcess(ProcessInfo.hProcess, 1);
            Break;
          end;
          Available := 0;
          if not PeekNamedPipe(StdOutRead, nil, 0, @Dummy, @Available, nil) or (Available = 0) then
            Break;
          if Available > SizeOf(Buffer) then
            Available := SizeOf(Buffer);
          if not ReadFile(StdOutRead, Buffer[0], Available, BytesRead, nil) or (BytesRead = 0) then
            Break;
          Stream.Write(Buffer[0], BytesRead);
        until False;
        Break;
      end;
    end;

    WaitForSingleObject(ProcessInfo.hProcess, 250);
    ExitCode := 0;
    if GetExitCodeProcess(ProcessInfo.hProcess, ExitCode) then
      AResult.ExitCode := Integer(ExitCode)
    else
      AResult.ExitCode := -1;

    SetLength(Bytes, Stream.Size);
    if Stream.Size > 0 then
      Move(Stream.Memory^, Bytes[0], Stream.Size);
    AResult.Output := UTF8ToUnicodeLenient(Bytes);
    Result := not AResult.Cancelled and not AResult.TimedOut and (AResult.ExitCode = 0);
  finally
    if StdOutRead <> 0 then
      CloseHandle(StdOutRead);
    if StdOutWrite <> 0 then
      CloseHandle(StdOutWrite);
    if StdInRead <> 0 then
      CloseHandle(StdInRead);
    if StdInWrite <> 0 then
      CloseHandle(StdInWrite);
    if ProcessInfo.hThread <> 0 then
      CloseHandle(ProcessInfo.hThread);
    if ProcessInfo.hProcess <> 0 then
      CloseHandle(ProcessInfo.hProcess);
    Stream.Free;
  end;
end;

end.
