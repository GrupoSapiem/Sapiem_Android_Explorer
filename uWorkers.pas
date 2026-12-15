unit uWorkers;

interface

uses
  System.Classes,
  System.SysUtils,
  System.SyncObjs,
  uAppTypes;

type
  TAppThread = class;

  TWorkerStatusEvent = procedure(const AMessage: string; AProgress: Integer) of object;
  TWorkerLogEvent = procedure(const AMessage: string; AIsError: Boolean) of object;
  TWorkerDoneEvent = procedure(AThread: TAppThread; ASuccess: Boolean; const AMessage: string) of object;
  TWorkerItemsEvent = procedure(const AItems: TFileItemArray; ASide: TExplorerSide) of object;
  TDeviceEvent = procedure(const ASerial: string; AConnected: Boolean) of object;

  TAppThread = class(TThread)
  private
    FCancelEvent: TEvent;
    FOnStatus: TWorkerStatusEvent;
    FOnLog: TWorkerLogEvent;
    FOnDone: TWorkerDoneEvent;
  protected
    procedure CheckCancel; virtual;
    procedure DoStatus(const AMessage: string; AProgress: Integer = -1); virtual;
    procedure DoLog(const AMessage: string; AIsError: Boolean = False); virtual;
    procedure DoFinish(ASuccess: Boolean; const AMessage: string); virtual;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Cancel;
    property CancelEvent: TEvent read FCancelEvent;
    property OnStatus: TWorkerStatusEvent read FOnStatus write FOnStatus;
    property OnLog: TWorkerLogEvent read FOnLog write FOnLog;
    property OnDone: TWorkerDoneEvent read FOnDone write FOnDone;
  end;

  TListThread = class(TAppThread)
  private
    FSide: TExplorerSide;
    FPath: string;
    FSerial: string;
    FOnItems: TWorkerItemsEvent;
  protected
    procedure Execute; override;
  public
    constructor Create(ASide: TExplorerSide; const APath, ASerial: string);
    property Side: TExplorerSide read FSide;
    property OnItems: TWorkerItemsEvent read FOnItems write FOnItems;
  end;

  TMakeDirThread = class(TAppThread)
  private
    FSide: TExplorerSide;
    FParentPath: string;
    FNewName: string;
    FSerial: string;
  protected
    procedure Execute; override;
  public
    constructor Create(ASide: TExplorerSide; const AParentPath, ANewName, ASerial: string);
  end;

  TCopyThread = class(TAppThread)
  private
    FSourceSide: TExplorerSide;
    FTargetSide: TExplorerSide;
    FItems: TFileItemArray;
    FTargetPath: string;
    FSourceSerial: string;
    FTargetSerial: string;
    FMode: TCopyMode;
    procedure CopyOne(const AItem: TFileItem; AIndex, ACount: Integer);
    procedure CopyLocalFile(const ASource, ATarget: string);
    procedure CopyLocalFolder(const ASource, ATarget: string);
    procedure DeleteOne(const AItem: TFileItem);
  protected
    procedure Execute; override;
  public
    constructor Create(ASourceSide, ATargetSide: TExplorerSide; const AItems: TFileItemArray;
      const ATargetPath, ASourceSerial, ATargetSerial: string; AMode: TCopyMode);
  end;

  TDeviceWatchThread = class(TThread)
  private
    FStopEvent: TEvent;
    FOnDevice: TDeviceEvent;
    FOnLog: TWorkerLogEvent;
    FLastSerial: string;
    procedure Notify(const ASerial: string; AConnected: Boolean);
  protected
    procedure Execute; override;
    procedure TerminatedSet; override;
  public
    constructor Create;
    destructor Destroy; override;
    property OnDevice: TDeviceEvent read FOnDevice write FOnDevice;
    property OnLog: TWorkerLogEvent read FOnLog write FOnLog;
  end;

implementation

uses
  Winapi.Windows,
  System.IOUtils,
  uAdb,
  uLogger;

function FileTimeToDateTime(const AFileTime: TFileTime): TDateTime;
var
  SystemTime: TSystemTime;
begin
  Result := 0;
  if FileTimeToSystemTime(AFileTime, SystemTime) then
  begin
    try
      Result := EncodeDate(SystemTime.wYear, SystemTime.wMonth, SystemTime.wDay) +
        EncodeTime(SystemTime.wHour, SystemTime.wMinute, SystemTime.wSecond, 0);
    except
      Result := 0;
    end;
  end;
end;

constructor TAppThread.Create;
begin
  inherited Create(True);
  FCancelEvent := TEvent.Create(nil, True, False, '');
  FreeOnTerminate := False;
end;

destructor TAppThread.Destroy;
begin
  FCancelEvent.Free;
  inherited Destroy;
end;

procedure TAppThread.Cancel;
begin
  FCancelEvent.SetEvent;
  Terminate;
end;

procedure TAppThread.CheckCancel;
begin
  if Terminated or (FCancelEvent.WaitFor(0) = wrSignaled) then
    raise EOperationCancelled.Create('Operation cancelled by user.');
end;

procedure TAppThread.DoStatus(const AMessage: string; AProgress: Integer);
var
  Msg: string;
  ProgressValue: Integer;
  Callback: TWorkerStatusEvent;
begin
  Callback := FOnStatus;
  if not Assigned(Callback) then
    Exit;
  Msg := AMessage;
  ProgressValue := AProgress;
  TThread.Queue(Self,
    procedure
    begin
      if (not AppShuttingDown) and Assigned(Callback) then
        Callback(Msg, ProgressValue);
    end);
end;

procedure TAppThread.DoLog(const AMessage: string; AIsError: Boolean);
var
  Msg: string;
  IsError: Boolean;
  Callback: TWorkerLogEvent;
begin
  Log(AMessage);
  Callback := FOnLog;
  if not Assigned(Callback) then
    Exit;
  Msg := AMessage;
  IsError := AIsError;
  TThread.Queue(Self,
    procedure
    begin
      if (not AppShuttingDown) and Assigned(Callback) then
        Callback(Msg, IsError);
    end);
end;

procedure TAppThread.DoFinish(ASuccess: Boolean; const AMessage: string);
var
  Msg: string;
  Success: Boolean;
  ThreadRef: TAppThread;
  Callback: TWorkerDoneEvent;
begin
  Callback := FOnDone;
  if not Assigned(Callback) then
    Exit;
  Msg := AMessage;
  Success := ASuccess;
  ThreadRef := Self;
  TThread.Queue(Self,
    procedure
    begin
      if (not AppShuttingDown) and Assigned(Callback) then
        Callback(ThreadRef, Success, Msg);
    end);
end;

constructor TListThread.Create(ASide: TExplorerSide; const APath, ASerial: string);
begin
  inherited Create;
  FSide := ASide;
  FPath := APath;
  FSerial := ASerial;
end;

procedure TListThread.Execute;
var
  Items: TFileItemArray;
  MessageText, FolderPath, ItemName, FullPath: string;
  ItemsCopy: TFileItemArray;
  SideCopy: TExplorerSide;
  ItemsCallback: TWorkerItemsEvent;
  FindHandle: THandle;
  FindData: TWin32FindData;
  IsFolder: Boolean;
  SizeValue: Int64;
  ModifiedValue: TDateTime;

  procedure AddItem(const APath, AName: string; AIsFolder: Boolean; ASize: Int64;
    AModified: TDateTime);
  var
    Item: TFileItem;
  begin
    Item.Name := AName;
    Item.FullPath := APath;
    Item.IsFolder := AIsFolder;
    Item.IsParent := False;
    Item.Size := ASize;
    Item.Modified := AModified;
    Item.IconKey := FileIconKey(AName, AIsFolder);
    Item.Selected := False;
    SetLength(Items, Length(Items) + 1);
    Items[High(Items)] := Item;
  end;

begin
  try
    CheckCancel;
    DoStatus('Reading ' + SideName(FSide) + ': ' + FPath, -1);
    SetLength(Items, 0);
    if FSide = esLocal then
    begin
      FolderPath := IncludeTrailingPathDelimiter(NormalizeLocalPath(FPath));
      if not TDirectory.Exists(FolderPath) then
        raise Exception.Create('Folder not found: ' + FPath);
      FindHandle := FindFirstFile(PChar(FolderPath + '*'), FindData);
      if FindHandle <> INVALID_HANDLE_VALUE then
      try
        repeat
          CheckCancel;
          ItemName := FindData.cFileName;
          if (ItemName <> '.') and (ItemName <> '..') then
          begin
            IsFolder := (FindData.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0;
            FullPath := FolderPath + ItemName;
            SizeValue := Int64(FindData.nFileSizeLow) or
              (Int64(FindData.nFileSizeHigh) shl 32);
            if IsFolder then
              SizeValue := 0;
            ModifiedValue := FileTimeToDateTime(FindData.ftLastWriteTime);
            AddItem(FullPath, ItemName, IsFolder, SizeValue, ModifiedValue);
          end;
        until not FindNextFile(FindHandle, FindData);
      finally
        FindClose(FindHandle);
      end;
    end
    else
    begin
      if not TAdb.ListDirectory(FSerial, FPath, Items, CancelEvent) then
        raise Exception.Create(TAdb.LastError);
    end;
    MessageText := IntToStr(Length(Items)) + ' items read from ' + SideName(FSide);
    ItemsCallback := FOnItems;
    if Assigned(ItemsCallback) then
    begin
      ItemsCopy := Items;
      SideCopy := FSide;
      TThread.Queue(Self,
        procedure
        begin
          if (not AppShuttingDown) and Assigned(ItemsCallback) then
            ItemsCallback(ItemsCopy, SideCopy);
        end);
    end;
    DoLog(MessageText);
    DoFinish(True, MessageText);
  except
    on E: EOperationCancelled do
    begin
      DoLog('Listing cancelled: ' + E.Message, True);
      DoFinish(False, E.Message);
    end;
    on E: Exception do
    begin
      DoLog('Listing error: ' + E.Message, True);
      DoFinish(False, E.Message);
    end;
  end;
end;

constructor TMakeDirThread.Create(ASide: TExplorerSide; const AParentPath, ANewName, ASerial: string);
begin
  inherited Create;
  FSide := ASide;
  FParentPath := AParentPath;
  FNewName := ANewName;
  FSerial := ASerial;
end;

procedure TMakeDirThread.Execute;
var
  FullPath: string;
begin
  try
    CheckCancel;
    DoStatus('Creating folder ' + FNewName + ' on ' + SideName(FSide), -1);
    if FSide = esAndroid then
    begin
      FullPath := CombineAndroidPath(FParentPath, FNewName);
      if not TAdb.MakeDirectory(FSerial, FullPath, CancelEvent) then
        raise Exception.Create(TAdb.LastError);
    end
    else
    begin
      FullPath := TPath.Combine(FParentPath, FNewName);
      TDirectory.CreateDirectory(FullPath);
    end;
    DoLog('Folder created: ' + FullPath);
    DoFinish(True, 'Folder created: ' + FNewName);
  except
    on E: EOperationCancelled do
    begin
      DoLog('Create folder cancelled', True);
      DoFinish(False, E.Message);
    end;
    on E: Exception do
    begin
      DoLog('Create folder error: ' + E.Message, True);
      DoFinish(False, E.Message);
    end;
  end;
end;

constructor TCopyThread.Create(ASourceSide, ATargetSide: TExplorerSide; const AItems: TFileItemArray;
  const ATargetPath, ASourceSerial, ATargetSerial: string; AMode: TCopyMode);
begin
  inherited Create;
  FSourceSide := ASourceSide;
  FTargetSide := ATargetSide;
  FItems := Copy(AItems);
  FTargetPath := ATargetPath;
  FSourceSerial := ASourceSerial;
  FTargetSerial := ATargetSerial;
  FMode := AMode;
end;

procedure TCopyThread.CopyLocalFile(const ASource, ATarget: string);
var
  SourceStream, TargetStream: TFileStream;
  Buffer: array[0..65535] of Byte;
  ReadCount: Integer;
begin
  TDirectory.CreateDirectory(TPath.GetDirectoryName(ATarget));
  SourceStream := TFileStream.Create(ASource, fmOpenRead or fmShareDenyNone);
  TargetStream := TFileStream.Create(ATarget, fmCreate);
  try
    repeat
      CheckCancel;
      ReadCount := SourceStream.Read(Buffer[0], SizeOf(Buffer));
      if ReadCount > 0 then
        TargetStream.Write(Buffer[0], ReadCount);
    until ReadCount = 0;
  finally
    TargetStream.Free;
    SourceStream.Free;
  end;
  TFile.SetLastWriteTime(ATarget, TFile.GetLastWriteTime(ASource));
end;

procedure TCopyThread.CopyLocalFolder(const ASource, ATarget: string);
var
  Files, Dirs: TArray<string>;
  I: Integer;
  Name: string;
begin
  CheckCancel;
  TDirectory.CreateDirectory(ATarget);
  Files := TDirectory.GetFiles(ASource, '*', TSearchOption.soTopDirectoryOnly);
  for I := 0 to High(Files) do
    CopyLocalFile(Files[I], TPath.Combine(ATarget, TPath.GetFileName(Files[I])));
  Dirs := TDirectory.GetDirectories(ASource, '*', TSearchOption.soTopDirectoryOnly);
  for I := 0 to High(Dirs) do
  begin
    Name := TPath.GetFileName(Dirs[I]);
    CopyLocalFolder(Dirs[I], TPath.Combine(ATarget, Name));
  end;
end;

procedure TCopyThread.DeleteOne(const AItem: TFileItem);
begin
  CheckCancel;
  if FSourceSide = esAndroid then
  begin
    if not TAdb.DeleteItem(FSourceSerial, AItem.FullPath, AItem.IsFolder, CancelEvent) then
      raise Exception.Create(TAdb.LastError);
  end
  else if AItem.IsFolder then
    TDirectory.Delete(AItem.FullPath, True)
  else
    TFile.Delete(AItem.FullPath);
end;

procedure TCopyThread.CopyOne(const AItem: TFileItem; AIndex, ACount: Integer);
var
  TargetPath: string;
  Percent: Integer;
begin
  CheckCancel;
  if FTargetSide = esAndroid then
    TargetPath := CombineAndroidPath(FTargetPath, AItem.Name)
  else
    TargetPath := TPath.Combine(FTargetPath, AItem.Name);
  Percent := Trunc((AIndex / ACount) * 100);
  DoStatus('(' + IntToStr(AIndex + 1) + '/' + IntToStr(ACount) + ') ' + AItem.Name, Percent);

  if (FSourceSide = esLocal) and (FTargetSide = esLocal) then
  begin
    if AItem.IsFolder then
      CopyLocalFolder(AItem.FullPath, TargetPath)
    else
      CopyLocalFile(AItem.FullPath, TargetPath);
  end
  else if (FSourceSide = esAndroid) and (FTargetSide = esLocal) then
  begin
    if not TAdb.CopyToLocal(FSourceSerial, AItem.FullPath, TargetPath, CancelEvent) then
      raise Exception.Create(TAdb.LastError);
  end
  else if (FSourceSide = esLocal) and (FTargetSide = esAndroid) then
  begin
    if not TAdb.CopyFromLocal(FTargetSerial, AItem.FullPath, TargetPath, CancelEvent) then
      raise Exception.Create(TAdb.LastError);
  end
  else
  begin
    if not TAdb.CopyOnDevice(FSourceSerial, AItem.FullPath, TargetPath, AItem.IsFolder, CancelEvent) then
      raise Exception.Create(TAdb.LastError);
  end;
end;

procedure TCopyThread.Execute;
var
  I: Integer;
  Verb, MessageText: string;
begin
  try
    if FMode = cmMove then
      Verb := 'Moving'
    else
      Verb := 'Copying';
    DoLog(Verb + ' ' + IntToStr(Length(FItems)) + ' item(s) from ' + SideName(FSourceSide) +
      ' to ' + SideName(FTargetSide));
    if Length(FItems) = 0 then
      raise Exception.Create('No items selected.');
    for I := 0 to High(FItems) do
      CopyOne(FItems[I], I, Length(FItems));
    if FMode = cmMove then
      for I := 0 to High(FItems) do
      begin
        DoStatus('Removing source ' + FItems[I].Name, Trunc((I / Length(FItems)) * 100));
        DeleteOne(FItems[I]);
      end;
    MessageText := Verb + ' completed: ' + IntToStr(Length(FItems)) + ' item(s)';
    DoLog(MessageText);
    DoFinish(True, MessageText);
  except
    on E: EOperationCancelled do
    begin
      DoLog('Transfer cancelled: ' + E.Message, True);
      DoFinish(False, 'Cancelled. ' + E.Message);
    end;
    on E: Exception do
    begin
      DoLog('Transfer error: ' + E.Message, True);
      DoFinish(False, E.Message);
    end;
  end;
end;

constructor TDeviceWatchThread.Create;
begin
  inherited Create(True);
  FStopEvent := TEvent.Create(nil, True, False, '');
  FreeOnTerminate := False;
end;

destructor TDeviceWatchThread.Destroy;
begin
  FStopEvent.Free;
  inherited Destroy;
end;

procedure TDeviceWatchThread.TerminatedSet;
begin
  FStopEvent.SetEvent;
end;

procedure TDeviceWatchThread.Notify(const ASerial: string; AConnected: Boolean);
var
  Serial: string;
  Connected: Boolean;
  Callback: TDeviceEvent;
begin
  Callback := FOnDevice;
  if not Assigned(Callback) then
    Exit;
  Serial := ASerial;
  Connected := AConnected;
  TThread.Queue(Self,
    procedure
    begin
      if (not AppShuttingDown) and Assigned(Callback) then
        Callback(Serial, Connected);
    end);
end;

procedure TDeviceWatchThread.Execute;
var
  Devices: TArray<TAdbDevice>;
  Serial: string;
begin
  while not Terminated do
  begin
    try
      if TAdb.Devices(Devices, FStopEvent) and (Length(Devices) > 0) then
      begin
        Serial := Devices[0].Serial;
        if Serial <> FLastSerial then
        begin
          FLastSerial := Serial;
          Notify(Serial, True);
        end;
      end
      else if FLastSerial <> '' then
      begin
        FLastSerial := '';
        Notify('', False);
      end;
    except
      on E: Exception do
        Log('Device watcher: ' + E.Message, llWarning);
    end;
    if FStopEvent.WaitFor(3000) <> wrTimeout then
      Break;
  end;
end;

end.
