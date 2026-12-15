unit uMain;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  Winapi.Dwmapi,
  Winapi.MultiMon,
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  System.Generics.Defaults,
  System.IOUtils,
  System.Math,
  System.Rtti,
  System.Types,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.Forms,
  FMX.Graphics,
  FMX.Grid,
  FMX.ImgList,
  FMX.MultiResBitmap,
  FMX.Grid.Style,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Platform.Win,
  FMX.StdCtrls,
  FMX.Types,
  uAppTypes,
  uConfirmForm,
  uIconProvider,
  uLogForm,
  uLogger,
  uProgressForm,
  uSettings,
  uTheme,
  uWorkers, FMX.ScrollBox, FMX.Objects;

type
  TfrmMain = class(TForm)
    TitleBarPanel: TLayout;
    TitleBarLabel: TLabel;
    TitleBarMinimize: TButton;
    TitleBarMaximize: TButton;
    TitleBarClose: TButton;
    TopToolbar: TToolBar;
    TitleLabel: TLabel;
    lblDevice: TLabel;
    cmbTheme: TComboBox;
    chbLogging: TCheckBox;
    btnLog: TButton;
    btnCancelAll: TButton;
    LeftPanel: TLayout;
    LeftHeader: TLayout;
    LeftNavLayout: TLayout;
    lblAndroidTitle: TLabel;
    edtAndroidPath: TEdit;
    btnAndroidUp: TButton;
    btnAndroidRoot: TButton;
    btnAndroidRefresh: TButton;
    btnAndroidNewFolder: TButton;
    LeftActionLayout: TLayout;
    lblAndroidBookmarks: TLabel;
    cmbAndroidBookmarks: TComboBox;
    btnAndroidAddBookmark: TButton;
    btnAndroidRemoveBookmark: TButton;
    btnAndroidCopy: TButton;
    btnAndroidMove: TButton;
    gridAndroid: TGrid;
    SelectColumn: TStringColumn;
    IconColumn: TImageColumn;
    NameColumn: TStringColumn;
    SizeColumn: TStringColumn;
    DateColumn: TStringColumn;
    RightPanel: TLayout;
    RightHeader: TLayout;
    RightNavLayout: TLayout;
    lblPcTitle: TLabel;
    edtPcPath: TEdit;
    btnPcUp: TButton;
    btnPcRoot: TButton;
    btnPcRefresh: TButton;
    btnPcNewFolder: TButton;
    RightActionLayout: TLayout;
    lblPcBookmarks: TLabel;
    cmbPcBookmarks: TComboBox;
    btnPcAddBookmark: TButton;
    btnPcRemoveBookmark: TButton;
    btnPcCopy: TButton;
    btnPcMove: TButton;
    gridPc: TGrid;
    SelectColumn2: TStringColumn;
    IconColumn2: TImageColumn;
    NameColumn2: TStringColumn;
    SizeColumn2: TStringColumn;
    DateColumn2: TStringColumn;
    StatusBar1: TStatusBar;
    lblStatus: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure FormMouseUp(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure TitleBarDblClick(Sender: TObject);
    procedure TitleBarMinimizeClick(Sender: TObject);
    procedure TitleBarMaximizeClick(Sender: TObject);
    procedure TitleBarCloseClick(Sender: TObject);
    procedure AppException(Sender: TObject; E: Exception);
    procedure AppIdle(Sender: TObject; var Done: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
    procedure cmbThemeChange(Sender: TObject);
    procedure chbLoggingChange(Sender: TObject);
    procedure btnLogClick(Sender: TObject);
    procedure btnCancelAllClick(Sender: TObject);
    procedure btnAndroidUpClick(Sender: TObject);
    procedure btnPcUpClick(Sender: TObject);
    procedure btnAndroidRootClick(Sender: TObject);
    procedure btnPcRootClick(Sender: TObject);
    procedure btnAndroidRefreshClick(Sender: TObject);
    procedure btnPcRefreshClick(Sender: TObject);
    procedure btnAndroidNewFolderClick(Sender: TObject);
    procedure btnPcNewFolderClick(Sender: TObject);
    procedure btnAndroidAddBookmarkClick(Sender: TObject);
    procedure btnPcAddBookmarkClick(Sender: TObject);
    procedure btnAndroidRemoveBookmarkClick(Sender: TObject);
    procedure btnPcRemoveBookmarkClick(Sender: TObject);
    procedure btnAndroidCopyClick(Sender: TObject);
    procedure btnPcCopyClick(Sender: TObject);
    procedure btnAndroidMoveClick(Sender: TObject);
    procedure btnPcMoveClick(Sender: TObject);
    procedure BookmarkChange(Sender: TObject);
    procedure PathKeyDown(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
    procedure PathEnter(Sender: TObject);
    procedure GridGetValue(Sender: TObject; const ACol, ARow: Integer; var Value: TValue);
    procedure GridSetValue(Sender: TObject; const ACol, ARow: Integer; const Value: TValue);
    procedure GridHeaderClick(Column: TColumn);
    procedure GridDblClick(const Column: TColumn; const Row: Integer);
    procedure GridCellClick(const Column: TColumn; const Row: Integer);
    procedure GridDrawColumnCell(Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF; const Row: Integer; const Value: TValue; const State: TGridDrawStates);
    procedure GridKeyDown(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
    procedure GridEnter(Sender: TObject);
  private
    FItems: array[TExplorerSide] of TFileItemArray;
    FThreads: TList<TAppThread>;
    FDeviceWatcher: TDeviceWatchThread;
    FProgress: TfrmProgress;
    FLogForm: TfrmLog;
    FActiveSide: TExplorerSide;
    FBusy: Boolean;
    FPendingRefreshAndroid: Boolean;
    FPendingRefreshPc: Boolean;
    FFullScreen: Boolean;
    FDragging: Boolean;
    FDragStart: TPointF;
    FDragBounds: TRectF;
    FNormalBounds: TRectF;
    FLastDeviceSerial: string;
    FButtonImages: TImageList;
    procedure UpdateUIButtonIcons;
    procedure SetStatus(const AMessage: string);
    procedure RefreshSide(ASide: TExplorerSide);
    procedure ItemsReady(const AItems: TFileItemArray; ASide: TExplorerSide);
    procedure LoadBookmarks(ASide: TExplorerSide);
    procedure AddBookmark(ASide: TExplorerSide);
    procedure RemoveBookmark(ASide: TExplorerSide);
    function PathEdit(ASide: TExplorerSide): TEdit;
    function BookmarkCombo(ASide: TExplorerSide): TComboBox;
    function GridForSide(ASide: TExplorerSide): TGrid;
    procedure RefreshGridRows(ASide: TExplorerSide);
    function SideOfObject(Sender: TObject): TExplorerSide;
    function CurrentPath(ASide: TExplorerSide): string;
    procedure SetCurrentPath(ASide: TExplorerSide; const APath: string);
    procedure NavigateTo(ASide: TExplorerSide; const APath: string);
    function SelectedItems(ASide: TExplorerSide): TFileItemArray;
    procedure SortItems(ASide: TExplorerSide);
    procedure InsertParentItem(ASide: TExplorerSide; var AItems: TFileItemArray);
    procedure StartThread(AThread: TAppThread; const AMessage: string);
    procedure ThreadStatus(const AMessage: string; AProgress: Integer);
    procedure ThreadLog(const AMessage: string; AIsError: Boolean);
    procedure ThreadDone(AThread: TAppThread; ASuccess: Boolean; const AMessage: string);
    procedure DeviceChanged(const ASerial: string; AConnected: Boolean);
    procedure PerformCopy(AMode: TCopyMode);
    procedure PerformNewFolder;
    procedure CancelActive(Sender: TObject);
    procedure HandleShortcut(var Key: Word; var KeyChar: Char; Shift: TShiftState);
    procedure BringToFrontNow;
    procedure ApplyTitleBarTheme;
    procedure InstallAppSubclass;
    procedure InstallFormSubclass;
    procedure UpdateDragPosition;
    procedure EndDrag;
    procedure SetFullScreen(AEnable: Boolean);
    function BookmarkPath(const AValue: string): string;
    function BookmarkName(const AValue: string): string;
    procedure ClearSelection(ASide: TExplorerSide);
    procedure SetSortForColumn(ASide: TExplorerSide; AColumn: TSortColumn);
    procedure UpdateSortHeaders;
  end;

var
  frmMain: TfrmMain;

implementation

{$R *.fmx}

uses
  uAdb;

const
  DWMWA_USE_IMMERSIVE_DARK_MODE_AE = 20;
  DWMWA_CAPTION_COLOR_AE = 35;
  DWMWA_TEXT_COLOR_AE = 36;

var
  OriginalAppWndProc: NativeInt = 0;
  AppSubclassed: Boolean = False;
  AppMinimizedPending: Boolean = False;
  OriginalFormWndProc: NativeInt = 0;
  FormSubclassed: Boolean = False;

procedure StartupTrace(const AMessage: string); forward;

function AppWndProc(HWnd: THandle; Msg: LongWord; WParam, LParam: NativeInt): NativeInt; stdcall;
var
  Wnd: THandle;
  IsRestore: Boolean;
begin
  IsRestore := AppMinimizedPending and (Msg = WM_SYSCOMMAND) and ((WParam and $FFF0) = SC_RESTORE);
  Result := CallWindowProc(TFNWndProc(Pointer(OriginalAppWndProc)), HWnd, Msg, WParam, LParam);
  if IsRestore then
  begin
    AppMinimizedPending := False;
    if frmMain <> nil then
    begin
      Wnd := FormToHWND(frmMain);
      if Wnd <> 0 then
      begin
        ShowWindow(Wnd, SW_RESTORE);
        ShowWindow(Wnd, SW_SHOW);
      end;
      frmMain.BringToFront;
    end;
  end;
end;

function FormWndProc(HWnd: THandle; Msg: LongWord; WParam, LParam: NativeInt): NativeInt; stdcall;
begin
  Result := CallWindowProc(TFNWndProc(Pointer(OriginalFormWndProc)), HWnd, Msg, WParam, LParam);
  if (frmMain = nil) or (not frmMain.FDragging) then
    Exit;
  case Msg of
    WM_MOUSEMOVE:
      frmMain.UpdateDragPosition;
    WM_LBUTTONUP:
      frmMain.EndDrag;
  end;
end;

function AlphaColorToColorRef(AColor: TAlphaColor): COLORREF;
var
  ColorRec: TAlphaColorRec;
begin
  ColorRec.Color := AColor;
  Result := COLORREF(ColorRec.R or (ColorRec.G shl 8) or (ColorRec.B shl 16));
end;

const
  BtnImageClose = 0;
  BtnImageMinimize = 1;
  BtnImageMaximize = 2;
  BtnImageRestore = 3;
  BtnImageBookmarkAdd = 4;
  BtnImageBookmarkDelete = 5;

function CreateButtonBitmap(AIndex: Integer; AColor, AAccent: TAlphaColor): TBitmap;
var
  Canvas: TCanvas;
begin
  Result := TBitmap.Create(20, 20);
  Result.Clear(TAlphaColorRec.Null);
  Canvas := Result.Canvas;
  Canvas.BeginScene;
  try
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := AColor;
    Canvas.Stroke.Thickness := 1.5;
    case AIndex of
      BtnImageClose:
        begin
          Canvas.DrawLine(PointF(5.5, 5.5), PointF(14.5, 14.5), 1);
          Canvas.DrawLine(PointF(14.5, 5.5), PointF(5.5, 14.5), 1);
        end;
      BtnImageMinimize:
        Canvas.DrawLine(PointF(4, 10), PointF(16, 10), 1);
      BtnImageMaximize:
        Canvas.DrawRect(RectF(4.5, 4.5, 15.5, 15.5), 1);
      BtnImageRestore:
        begin
          Canvas.DrawRect(RectF(3.5, 3.5, 13.5, 13.5), 1);
          Canvas.DrawRect(RectF(6.5, 6.5, 16.5, 16.5), 1);
        end;
      BtnImageBookmarkAdd, BtnImageBookmarkDelete:
        begin
          Canvas.Stroke.Thickness := 1.4;
          Canvas.DrawLine(PointF(6, 3), PointF(14, 3), 1);
          Canvas.DrawLine(PointF(6, 3), PointF(6, 17), 1);
          Canvas.DrawLine(PointF(6, 17), PointF(10, 13.5), 1);
          Canvas.DrawLine(PointF(10, 13.5), PointF(14, 17), 1);
          Canvas.DrawLine(PointF(14, 17), PointF(14, 3), 1);
          Canvas.Stroke.Color := AAccent;
          Canvas.Stroke.Thickness := 1.6;
          if AIndex = BtnImageBookmarkAdd then
          begin
            Canvas.DrawLine(PointF(10, 6.5), PointF(10, 11.5), 1);
            Canvas.DrawLine(PointF(7.5, 9), PointF(12.5, 9), 1);
          end
          else
          begin
            Canvas.DrawLine(PointF(8, 7), PointF(12, 11), 1);
            Canvas.DrawLine(PointF(12, 7), PointF(8, 11), 1);
          end;
        end;
    end;
  finally
    Canvas.EndScene;
  end;
end;

function AddButtonBitmapToImageList(AImageList: TImageList; const AName: string;
  ABitmap: TBitmap): TImageIndex;
var
  SourceItem: TCustomSourceItem;
  BitmapItem: TCustomBitmapItem;
  DestinationItem: TCustomDestinationItem;
  Layer: TLayer;
begin
  SourceItem := AImageList.Source.Add;
  SourceItem.Name := AName;
  SourceItem.MultiResBitmap.SizeKind := TSizeKind.Custom;
  SourceItem.MultiResBitmap.Width := ABitmap.Width;
  SourceItem.MultiResBitmap.Height := ABitmap.Height;
  BitmapItem := SourceItem.MultiResBitmap.Add;
  BitmapItem.Scale := 1;
  BitmapItem.Bitmap.Assign(ABitmap);
  BitmapItem.Dormant := False;
  DestinationItem := AImageList.Destination.Add;
  Layer := DestinationItem.Layers.Add;
  Layer.Name := AName;
  Layer.SourceRect.Rect := RectF(0, 0, ABitmap.Width, ABitmap.Height);
  Result := DestinationItem.Index;
end;

procedure StartupTrace(const AMessage: string);
var
  DirName, FileName: string;
begin
  DirName := System.IOUtils.TPath.Combine(System.IOUtils.TPath.GetDirectoryName(ParamStr(0)), 'Logs');
  TDirectory.CreateDirectory(DirName);
  FileName := System.IOUtils.TPath.Combine(DirName, 'startup_trace.txt');
  TFile.AppendAllText(FileName,
    FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now) + ' ' + AMessage + sLineBreak,
    TEncoding.UTF8);
end;

procedure TfrmMain.AppException(Sender: TObject; E: Exception);
begin
  StartupTrace('Unhandled exception: ' + E.ClassName + ': ' + E.Message +
    ' at 0x' + IntToHex(NativeUInt(ExceptAddr), 16));
end;

procedure TfrmMain.AppIdle(Sender: TObject; var Done: Boolean);
var
  Wnd, AppWnd: HWND;
begin
  if not AppMinimizedPending then
    Exit;
  AppWnd := ApplicationHWND;
  if (AppWnd = 0) or IsIconic(AppWnd) then
    Exit;
  AppMinimizedPending := False;
  Wnd := FormToHWND(Self);
  if Wnd <> 0 then
    ShowWindow(Wnd, SW_RESTORE);
  BringToFrontNow;
end;

procedure TfrmMain.InstallAppSubclass;
var
  AppWnd: HWND;
begin
  AppWnd := ApplicationHWND;
  if (AppWnd = 0) or AppSubclassed then
    Exit;
  OriginalAppWndProc := GetWindowLongPtr(AppWnd, GWLP_WNDPROC);
  if OriginalAppWndProc <> 0 then
  begin
    SetWindowLongPtr(AppWnd, GWLP_WNDPROC, NativeInt(@AppWndProc));
    AppSubclassed := True;
  end;
end;

procedure TfrmMain.InstallFormSubclass;
var
  Wnd: THandle;
begin
  Wnd := FormToHWND(Self);
  if (Wnd = 0) or FormSubclassed then
    Exit;
  OriginalFormWndProc := GetWindowLongPtr(Wnd, GWLP_WNDPROC);
  if OriginalFormWndProc <> 0 then
  begin
    SetWindowLongPtr(Wnd, GWLP_WNDPROC, NativeInt(@FormWndProc));
    FormSubclassed := True;
  end;
end;

procedure TfrmMain.ApplyTitleBarTheme;
var
  Wnd: HWND;
  Style, UseDark: Integer;
  CaptionColor, TextColor: COLORREF;
  CaptionAlpha, TextAlpha: TAlphaColor;
begin
  Wnd := FormToHWND(Self);
  if Wnd = 0 then
    Exit;
  Style := GetWindowLong(Wnd, GWL_STYLE);
  SetWindowLong(Wnd, GWL_STYLE, Style or WS_THICKFRAME);
  SetWindowPos(Wnd, 0, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_FRAMECHANGED);
  UseDark := 1;
  DwmSetWindowAttribute(Wnd, DWMWA_USE_IMMERSIVE_DARK_MODE_AE, @UseDark, SizeOf(UseDark));
  if AppSettings.ThemeIndex = 0 then
  begin
    CaptionAlpha := TAlphaColor($FFF6F6F6);
    TextAlpha := TAlphaColor($FF1F2933);
  end
  else
  begin
    CaptionAlpha := TAlphaColor($FF2A313B);
    TextAlpha := TAlphaColor($FFEAF2FF);
  end;
  CaptionColor := AlphaColorToColorRef(CaptionAlpha);
  TextColor := AlphaColorToColorRef(TextAlpha);
  DwmSetWindowAttribute(Wnd, DWMWA_CAPTION_COLOR_AE, @CaptionColor, SizeOf(CaptionColor));
  DwmSetWindowAttribute(Wnd, DWMWA_TEXT_COLOR_AE, @TextColor, SizeOf(TextColor));
end;

procedure TfrmMain.UpdateUIButtonIcons;
var
  Bitmap: TBitmap;
  Foreground, Accent: TAlphaColor;
  I: Integer;
  Names: array[0..5] of string;
begin
  Names[BtnImageClose] := 'ui_close';
  Names[BtnImageMinimize] := 'ui_minimize';
  Names[BtnImageMaximize] := 'ui_maximize';
  Names[BtnImageRestore] := 'ui_restore';
  Names[BtnImageBookmarkAdd] := 'ui_bookmark_add';
  Names[BtnImageBookmarkDelete] := 'ui_bookmark_delete';
  if AppSettings.ThemeIndex = 0 then
  begin
    Foreground := TAlphaColor($FF1F2933);
    Accent := TAlphaColor($FF0078D7);
  end
  else
  begin
    Foreground := TAlphaColor($FFEAF2FF);
    Accent := TAlphaColor($FF4FA3F0);
  end;
  FreeAndNil(FButtonImages);
  FButtonImages := TImageList.Create(Self);
  for I := 0 to High(Names) do
  begin
    Bitmap := CreateButtonBitmap(I, Foreground, Accent);
    try
      AddButtonBitmapToImageList(FButtonImages, Names[I], Bitmap);
    finally
      Bitmap.Free;
    end;
  end;
  TitleBarClose.Images := FButtonImages;
  TitleBarClose.ImageIndex := BtnImageClose;
  TitleBarClose.Text := '';
  TitleBarMinimize.Images := FButtonImages;
  TitleBarMinimize.ImageIndex := BtnImageMinimize;
  TitleBarMinimize.Text := '';
  TitleBarMaximize.Images := FButtonImages;
  TitleBarMaximize.Text := '';
  btnAndroidAddBookmark.Images := FButtonImages;
  btnAndroidAddBookmark.ImageIndex := BtnImageBookmarkAdd;
  btnAndroidAddBookmark.Text := '';
  btnAndroidRemoveBookmark.Images := FButtonImages;
  btnAndroidRemoveBookmark.ImageIndex := BtnImageBookmarkDelete;
  btnAndroidRemoveBookmark.Text := '';
  btnPcAddBookmark.Images := FButtonImages;
  btnPcAddBookmark.ImageIndex := BtnImageBookmarkAdd;
  btnPcAddBookmark.Text := '';
  btnPcRemoveBookmark.Images := FButtonImages;
  btnPcRemoveBookmark.ImageIndex := BtnImageBookmarkDelete;
  btnPcRemoveBookmark.Text := '';
  if FFullScreen then
    TitleBarMaximize.ImageIndex := BtnImageRestore
  else
    TitleBarMaximize.ImageIndex := BtnImageMaximize;
end;

procedure TfrmMain.SetFullScreen(AEnable: Boolean);
var
  Wnd: HWND;
  Monitor: HMONITOR;
  Info: MONITORINFO;
  R: TRectF;
begin
  Wnd := FormToHWND(Self);
  if (Wnd = 0) or (AEnable = FFullScreen) then
    Exit;
  if AEnable then
  begin
    FNormalBounds := BoundsF;
    WindowState := TWindowState.wsMaximized;
    Monitor := MonitorFromWindow(Wnd, MONITOR_DEFAULTTONEAREST);
    FillChar(Info, SizeOf(Info), 0);
    Info.cbSize := SizeOf(Info);
    if GetMonitorInfo(Monitor, @Info) then
      R := TRectF.Create(Info.rcWork.Left, Info.rcWork.Top, Info.rcWork.Right, Info.rcWork.Bottom)
    else
      R := TRectF.Create(0, 0, Screen.Width, Screen.Height);
    BoundsF := R;
    SetWindowPos(Wnd, HWND_NOTOPMOST, Round(R.Left), Round(R.Top), Round(R.Width), Round(R.Height),
      SWP_SHOWWINDOW or SWP_FRAMECHANGED);
  end
  else
  begin
    WindowState := TWindowState.wsNormal;
    BoundsF := FNormalBounds;
    SetWindowPos(Wnd, HWND_NOTOPMOST, 0, 0, 0, 0,
      SWP_NOMOVE or SWP_NOSIZE or SWP_SHOWWINDOW);
  end;
  FFullScreen := AEnable;
  FormResize(Self);
end;

procedure TfrmMain.FormCreate(Sender: TObject);
begin
  StartupTrace('FormCreate enter');
  Application.OnException := AppException;
  Application.OnIdle := AppIdle;
  InstallAppSubclass;
  Caption := 'Sapiem Android Explorer [build 5]';
  Application.Title := Caption;
  TitleBarLabel.Text := Caption;
  FThreads := TList<TAppThread>.Create;
  FActiveSide := esAndroid;
  FLastDeviceSerial := AppSettings.AndroidSerial;
  SetLength(FItems[esAndroid], 0);
  SetLength(FItems[esLocal], 0);
  cmbTheme.ItemIndex := AppSettings.ThemeIndex;
  UpdateUIButtonIcons;
  chbLogging.IsChecked := AppSettings.LogEnabled;
  SetLogEnabled(AppSettings.LogEnabled);
  edtAndroidPath.Text := NormalizeAndroidPath(AppSettings.AndroidPath);
  edtPcPath.Text := NormalizeLocalPath(AppSettings.LocalPath);
  LoadBookmarks(esAndroid);
  LoadBookmarks(esLocal);
  UpdateSortHeaders;
  gridAndroid.RowCount := 0;
  gridPc.RowCount := 0;
  btnAndroidCopy.Text := 'Copy to PC  >';
  btnAndroidMove.Text := 'Move to PC  >';
  btnPcCopy.Text := '<  Copy to Android';
  btnPcMove.Text := '<  Move to Android';
  lblDevice.Text := 'Device: searching...';
  SetStatus('Ready. F5 refresh, F6 copy, F7 move/cut, Ctrl+N new folder.');
  Log('Application started');
  FDeviceWatcher := TDeviceWatchThread.Create;
  FDeviceWatcher.OnDevice := DeviceChanged;
  FDeviceWatcher.OnLog := ThreadLog;
  FDeviceWatcher.Start;
  StartupTrace('FormCreate watcher started; queueing startup');
  TThread.Queue(nil,
    procedure
    begin
      try
        StartupTrace('Startup queue enter');
        if TThemeManager.Apply(AppSettings.ThemeIndex) then
          StartupTrace('Theme applied')
        else
          StartupTrace('Theme failed');
        StartupTrace('Calling Show');
        Show;
        StartupTrace('Show done; calling BringToFront');
        InstallAppSubclass;
        InstallFormSubclass;
        BringToFront;
        ApplyTitleBarTheme;
        UpdateUIButtonIcons;
        StartupTrace('Calling initial RefreshSide');
        RefreshSide(esLocal);
        StartupTrace('Initial RefreshSide done');
      except
        on E: Exception do
          StartupTrace('Startup queue error: ' + E.Message);
      end;
    end);

end;

procedure TfrmMain.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  AppShuttingDown := True;
  SaveAppSettings;
  Log('Application closing');
end;

procedure TfrmMain.FormDestroy(Sender: TObject);
var
  I: Integer;
  Thread: TAppThread;
  AppWnd: HWND;
  FormWnd: HWND;
begin
  AppShuttingDown := True;
  FBusy := False;
  Application.OnIdle := nil;
  if AppSubclassed then
  begin
    AppWnd := ApplicationHWND;
    if AppWnd <> 0 then
      SetWindowLongPtr(AppWnd, GWLP_WNDPROC, OriginalAppWndProc);
    AppSubclassed := False;
    OriginalAppWndProc := 0;
  end;
  if FormSubclassed then
  begin
    FormWnd := FormToHWND(Self);
    if FormWnd <> 0 then
      SetWindowLongPtr(FormWnd, GWLP_WNDPROC, OriginalFormWndProc);
    FormSubclassed := False;
    OriginalFormWndProc := 0;
  end;
  if FDragging then
  begin
    FDragging := False;
    ReleaseCapture;
  end;
  AppMinimizedPending := False;
  if FProgress <> nil then
    FProgress.OnCancel := nil;
  for I := FThreads.Count - 1 downto 0 do
  begin
    Thread := FThreads[I];
    Thread.OnStatus := nil;
    Thread.OnLog := nil;
    Thread.OnDone := nil;
    if Thread is TListThread then
      TListThread(Thread).OnItems := nil;
    Thread.Cancel;
  end;
  if FDeviceWatcher <> nil then
  begin
    FDeviceWatcher.OnDevice := nil;
    FDeviceWatcher.OnLog := nil;
    FDeviceWatcher.Terminate;
  end;
  for I := FThreads.Count - 1 downto 0 do
  begin
    FThreads[I].WaitFor;
    TThread.RemoveQueuedEvents(FThreads[I]);
    FThreads[I].Free;
  end;
  FThreads.Free;
  if FDeviceWatcher <> nil then
  begin
    FDeviceWatcher.WaitFor;
    TThread.RemoveQueuedEvents(FDeviceWatcher);
    FDeviceWatcher.Free;
    FDeviceWatcher := nil;
  end;
  if FProgress <> nil then
  begin
    FProgress.Free;
    FProgress := nil;
  end;
  if FLogForm <> nil then
  begin
    FLogForm.Free;
    FLogForm := nil;
  end;
  TIconProvider.ClearCache;
  FreeAndNil(FButtonImages);
end;

procedure TfrmMain.FormResize(Sender: TObject);
begin
  if ClientWidth > 600 then
    LeftPanel.Width := ClientWidth div 2;
  if FButtonImages = nil then
    Exit;
  if FFullScreen then
    TitleBarMaximize.ImageIndex := BtnImageRestore
  else
    TitleBarMaximize.ImageIndex := BtnImageMaximize;
end;

procedure TfrmMain.UpdateDragPosition;
var
  P: TPointF;
  NewLeft, NewTop: Single;
begin
  if not FDragging then
    Exit;
  P := Screen.MousePos;
  NewLeft := FDragBounds.Left + P.X - FDragStart.X;
  NewTop := FDragBounds.Top + P.Y - FDragStart.Y;
  BoundsF := TRectF.Create(NewLeft, NewTop, NewLeft + FDragBounds.Width, NewTop + FDragBounds.Height);
end;

procedure TfrmMain.EndDrag;
begin
  if not FDragging then
    Exit;
  FDragging := False;
  ReleaseCapture;
end;

procedure TfrmMain.FormMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Single);
begin
  UpdateDragPosition;
end;

procedure TfrmMain.FormMouseUp(Sender: TObject; Shift: TShiftState; X, Y: Single);
begin
  EndDrag;
end;

procedure TfrmMain.TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Integer(Button) <> 0 then
    Exit;
  if FFullScreen or FDragging then
    Exit;
  FDragging := True;
  FDragStart := Screen.MousePos;
  FDragBounds := BoundsF;
  SetCapture(FormToHWND(Self));
end;

procedure TfrmMain.TitleBarDblClick(Sender: TObject);
begin
  SetFullScreen(not FFullScreen);
end;

procedure TfrmMain.TitleBarMinimizeClick(Sender: TObject);
var
  AppWnd, Wnd: HWND;
begin
  AppMinimizedPending := True;
  AppWnd := ApplicationHWND;
  if AppWnd <> 0 then
    ShowWindow(AppWnd, SW_MINIMIZE);
  Wnd := FormToHWND(Self);
  if Wnd <> 0 then
    ShowWindow(Wnd, SW_MINIMIZE);
end;

procedure TfrmMain.TitleBarMaximizeClick(Sender: TObject);
begin
  SetFullScreen(not FFullScreen);
end;

procedure TfrmMain.TitleBarCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmMain.FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
begin
  HandleShortcut(Key, KeyChar, Shift);
end;

procedure TfrmMain.GridKeyDown(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
begin
  HandleShortcut(Key, KeyChar, Shift);
end;

procedure TfrmMain.HandleShortcut(var Key: Word; var KeyChar: Char; Shift: TShiftState);
begin
  case Key of
    vkF5:
      begin
        RefreshSide(FActiveSide);
        Key := 0;
      end;
    vkF6:
      begin
        PerformCopy(cmCopy);
        Key := 0;
      end;
    vkF7:
      begin
        PerformCopy(cmMove);
        Key := 0;
      end;
    ord('N'):
      begin
        if ssCtrl in Shift then
        begin
          PerformNewFolder;
          Key := 0;
          KeyChar := #0;
        end;
      end;
    ord('L'):
      begin
        if ssCtrl in Shift then
        begin
          PathEdit(FActiveSide).SetFocus;
          Key := 0;
          KeyChar := #0;
        end;
      end;
  end;
end;

procedure TfrmMain.cmbThemeChange(Sender: TObject);
begin
  AppSettings.ThemeIndex := cmbTheme.ItemIndex;
  if not TThemeManager.Apply(AppSettings.ThemeIndex) then
    SetStatus('Theme could not be loaded.');
  ApplyTitleBarTheme;
  UpdateUIButtonIcons;
  SaveAppSettings;
  SetStatus('Theme: ' + TThemeManager.Name(AppSettings.ThemeIndex));
end;

procedure TfrmMain.chbLoggingChange(Sender: TObject);
begin
  AppSettings.LogEnabled := chbLogging.IsChecked;
  SetLogEnabled(AppSettings.LogEnabled);
  SaveAppSettings;
  Log('Logging changed to ' + BoolToStr(AppSettings.LogEnabled, True));
end;

procedure TfrmMain.btnLogClick(Sender: TObject);
begin
  if FLogForm = nil then
    FLogForm := TfrmLog.Create(Self);
  FLogForm.ShowLog;
end;

procedure TfrmMain.btnCancelAllClick(Sender: TObject);
begin
  CancelActive(Sender);
end;

procedure TfrmMain.btnAndroidUpClick(Sender: TObject);
begin
  NavigateTo(esAndroid, ParentAndroidPath(CurrentPath(esAndroid)));
end;

procedure TfrmMain.btnPcUpClick(Sender: TObject);
begin
  NavigateTo(esLocal, ParentLocalPath(CurrentPath(esLocal)));
end;

procedure TfrmMain.btnAndroidRootClick(Sender: TObject);
begin
  NavigateTo(esAndroid, '/sdcard');
end;

procedure TfrmMain.btnPcRootClick(Sender: TObject);
begin
  NavigateTo(esLocal, System.IOUtils.TPath.GetPathRoot(CurrentPath(esLocal)));
end;

procedure TfrmMain.btnAndroidRefreshClick(Sender: TObject);
begin
  RefreshSide(esAndroid);
end;

procedure TfrmMain.btnPcRefreshClick(Sender: TObject);
begin
  RefreshSide(esLocal);
end;

procedure TfrmMain.btnAndroidNewFolderClick(Sender: TObject);
begin
  FActiveSide := esAndroid;
  PerformNewFolder;
end;

procedure TfrmMain.btnPcNewFolderClick(Sender: TObject);
begin
  FActiveSide := esLocal;
  PerformNewFolder;
end;

procedure TfrmMain.btnAndroidCopyClick(Sender: TObject);
begin
  FActiveSide := esAndroid;
  PerformCopy(cmCopy);
end;

procedure TfrmMain.btnPcCopyClick(Sender: TObject);
begin
  FActiveSide := esLocal;
  PerformCopy(cmCopy);
end;

procedure TfrmMain.btnAndroidMoveClick(Sender: TObject);
begin
  FActiveSide := esAndroid;
  PerformCopy(cmMove);
end;

procedure TfrmMain.btnPcMoveClick(Sender: TObject);
begin
  FActiveSide := esLocal;
  PerformCopy(cmMove);
end;

procedure TfrmMain.btnAndroidAddBookmarkClick(Sender: TObject);
begin
  AddBookmark(esAndroid);
end;

procedure TfrmMain.btnPcAddBookmarkClick(Sender: TObject);
begin
  AddBookmark(esLocal);
end;

procedure TfrmMain.btnAndroidRemoveBookmarkClick(Sender: TObject);
begin
  RemoveBookmark(esAndroid);
end;

procedure TfrmMain.btnPcRemoveBookmarkClick(Sender: TObject);
begin
  RemoveBookmark(esLocal);
end;

procedure TfrmMain.BookmarkChange(Sender: TObject);
var
  Side: TExplorerSide;
  Combo: TComboBox;
  List: TStringList;
begin
  Side := SideOfObject(Sender);
  Combo := BookmarkCombo(Side);
  if Side = esAndroid then
    List := AppSettings.AndroidBookmarks
  else
    List := AppSettings.LocalBookmarks;
  if (Combo.ItemIndex < 0) or (Combo.ItemIndex >= List.Count) then
    Exit;
  NavigateTo(Side, BookmarkPath(List[Combo.ItemIndex]));
end;

procedure TfrmMain.PathKeyDown(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
var
  Side: TExplorerSide;
begin
  Side := SideOfObject(Sender);
  if Key = vkReturn then
  begin
    NavigateTo(Side, PathEdit(Side).Text);
    Key := 0;
    KeyChar := #0;
  end
  else if Key = vkEscape then
  begin
    PathEdit(Side).Text := CurrentPath(Side);
    Key := 0;
  end;
end;

procedure TfrmMain.PathEnter(Sender: TObject);
begin
  FActiveSide := SideOfObject(Sender);
end;

procedure TfrmMain.GridEnter(Sender: TObject);
begin
  FActiveSide := SideOfObject(Sender);
end;

procedure TfrmMain.GridGetValue(Sender: TObject; const ACol, ARow: Integer; var Value: TValue);
var
  Side: TExplorerSide;
  Item: TFileItem;
begin
  Side := SideOfObject(Sender);
  if (ARow < 0) or (ARow >= Length(FItems[Side])) then
  begin
    Value := TValue.From<string>('');
    Exit;
  end;
  Item := FItems[Side][ARow];
  case ACol of
    0: Value := TValue.From<string>('');
    1: Value := TValue.From<TBitmap>(TIconProvider.GetIcon(Item.IconKey));
    2: Value := TValue.From<string>(Item.Name);
    3:
      begin
        if Item.IsParent then
          Value := TValue.From<string>('')
        else if Item.IsFolder then
          Value := TValue.From<string>('<DIR>')
        else
          Value := TValue.From<string>(FormatSize(Item.Size));
      end;
    4:
      begin
        if Item.IsParent or (Item.Modified = 0) then
          Value := TValue.From<string>('')
        else
          Value := TValue.From<string>(FormatDateTime('yyyy-mm-dd hh:nn', Item.Modified));
      end;
  else
    Value := TValue.From<string>('');
  end;
end;

procedure TfrmMain.GridSetValue(Sender: TObject; const ACol, ARow: Integer; const Value: TValue);
var
  Side: TExplorerSide;
  Grid: TGrid;
begin
  if ACol <> 0 then
    Exit;
  Side := SideOfObject(Sender);
  if (ARow < 0) or (ARow >= Length(FItems[Side])) then
    Exit;
  FItems[Side][ARow].Selected := Value.AsBoolean;
  Grid := GridForSide(Side);
  Grid.Repaint;
end;

procedure TfrmMain.GridHeaderClick(Column: TColumn);
var
  Side: TExplorerSide;
  SortColumn: TSortColumn;
begin
  Side := esAndroid;
  if (Column = NameColumn) or (Column = NameColumn2) then
  begin
    SortColumn := scName;
    if Column = NameColumn2 then
      Side := esLocal;
  end
  else if (Column = SizeColumn) or (Column = SizeColumn2) then
  begin
    SortColumn := scSize;
    if Column = SizeColumn2 then
      Side := esLocal;
  end
  else if (Column = DateColumn) or (Column = DateColumn2) then
  begin
    SortColumn := scDate;
    if Column = DateColumn2 then
      Side := esLocal;
  end
  else
    Exit;
  SetSortForColumn(Side, SortColumn);
end;

procedure TfrmMain.SetSortForColumn(ASide: TExplorerSide; AColumn: TSortColumn);
var
  CurrentColumn: TSortColumn;
  Descending: Boolean;
begin
  if ASide = esAndroid then
  begin
    CurrentColumn := AppSettings.AndroidSortColumn;
    Descending := AppSettings.AndroidSortDescending;
  end
  else
  begin
    CurrentColumn := AppSettings.LocalSortColumn;
    Descending := AppSettings.LocalSortDescending;
  end;
  if CurrentColumn = AColumn then
    Descending := not Descending
  else
    Descending := False;
  if ASide = esAndroid then
  begin
    AppSettings.AndroidSortColumn := AColumn;
    AppSettings.AndroidSortDescending := Descending;
  end
  else
  begin
    AppSettings.LocalSortColumn := AColumn;
    AppSettings.LocalSortDescending := Descending;
  end;
  UpdateSortHeaders;
  SortItems(ASide);
  RefreshGridRows(ASide);
  SaveAppSettings;
end;

procedure TfrmMain.UpdateSortHeaders;
var
  AndroidColumn, LocalColumn: TSortColumn;
  AndroidDescending, LocalDescending: Boolean;

  function Suffix(AColumn: TSortColumn; ADescending: Boolean; AExpected: TSortColumn): string;
  begin
    if AColumn <> AExpected then
      Result := ''
    else if ADescending then
      Result := ' ▼'
    else
      Result := ' ▲';
  end;

begin
  AndroidColumn := AppSettings.AndroidSortColumn;
  AndroidDescending := AppSettings.AndroidSortDescending;
  LocalColumn := AppSettings.LocalSortColumn;
  LocalDescending := AppSettings.LocalSortDescending;
  NameColumn.Header := 'Name' + Suffix(AndroidColumn, AndroidDescending, scName);
  SizeColumn.Header := 'Size' + Suffix(AndroidColumn, AndroidDescending, scSize);
  DateColumn.Header := 'Date' + Suffix(AndroidColumn, AndroidDescending, scDate);
  NameColumn2.Header := 'Name' + Suffix(LocalColumn, LocalDescending, scName);
  SizeColumn2.Header := 'Size' + Suffix(LocalColumn, LocalDescending, scSize);
  DateColumn2.Header := 'Date' + Suffix(LocalColumn, LocalDescending, scDate);
end;

procedure TfrmMain.SortItems(ASide: TExplorerSide);
var
  Column: TSortColumn;
  Descending: Boolean;
  Comparer: IComparer<TFileItem>;
begin
  if ASide = esAndroid then
  begin
    Column := AppSettings.AndroidSortColumn;
    Descending := AppSettings.AndroidSortDescending;
  end
  else
  begin
    Column := AppSettings.LocalSortColumn;
    Descending := AppSettings.LocalSortDescending;
  end;
  Comparer := TComparer<TFileItem>.Construct(
    function(const L, R: TFileItem): Integer
    var
      ResultValue: Integer;
    begin
      if L.IsParent <> R.IsParent then
      begin
        if L.IsParent then
          Exit(-1)
        else
          Exit(1);
      end;
      if L.IsFolder <> R.IsFolder then
      begin
        if L.IsFolder then
          Exit(-1)
        else
          Exit(1);
      end;
      case Column of
        scSize: ResultValue := CompareValue(L.Size, R.Size);
        scDate: ResultValue := CompareValue(L.Modified, R.Modified);
      else
        ResultValue := CompareText(L.Name, R.Name);
      end;
      if Descending then
        Result := -ResultValue
      else
        Result := ResultValue;
    end);
  TArray.Sort<TFileItem>(FItems[ASide], Comparer);
end;

procedure TfrmMain.InsertParentItem(ASide: TExplorerSide; var AItems: TFileItemArray);
var
  Path, Parent: string;
  I: Integer;
  Item: TFileItem;
begin
  Path := CurrentPath(ASide);
  if ASide = esAndroid then
  begin
    Path := NormalizeAndroidPath(Path);
    Parent := ParentAndroidPath(Path);
    if Parent = Path then
      Exit;
  end
  else
  begin
    Path := NormalizeLocalPath(Path);
    Parent := ParentLocalPath(Path);
    if SameText(Parent, Path) then
      Exit;
  end;
  SetLength(AItems, Length(AItems) + 1);
  for I := High(AItems) downto 1 do
    AItems[I] := AItems[I - 1];
  Item.Name := '..';
  Item.FullPath := Parent;
  Item.IsFolder := True;
  Item.IsParent := True;
  Item.Size := 0;
  Item.Modified := 0;
  Item.IconKey := '<up>';
  Item.Selected := False;
  AItems[0] := Item;
end;

procedure TfrmMain.GridDblClick(const Column: TColumn; const Row: Integer);
var
  Side: TExplorerSide;
  Item: TFileItem;
begin
  if FBusy then
    Exit;
  if Column = nil then
    Side := FActiveSide
  else
    Side := SideOfObject(Column);
  if (Row < 0) or (Row >= Length(FItems[Side])) then
    Exit;
  Item := FItems[Side][Row];
  if Item.IsFolder and (Item.FullPath <> '') then
    NavigateTo(Side, Item.FullPath);
end;

procedure TfrmMain.GridCellClick(const Column: TColumn; const Row: Integer);
var
  Side: TExplorerSide;
begin
  if (Column <> SelectColumn) and (Column <> SelectColumn2) then
    Exit;
  if FBusy then
    Exit;
  Side := SideOfObject(Column);
  if (Row < 0) or (Row >= Length(FItems[Side])) then
    Exit;
  if FItems[Side][Row].IsParent then
    Exit;
  FItems[Side][Row].Selected := not FItems[Side][Row].Selected;
  GridForSide(Side).Repaint;
end;

procedure TfrmMain.GridDrawColumnCell(Sender: TObject; const Canvas: TCanvas;
  const Column: TColumn; const Bounds: TRectF; const Row: Integer; const Value: TValue;
  const State: TGridDrawStates);
var
  Side: TExplorerSide;
  R: TRectF;
  CX, CY: Single;
begin
  if (Column <> SelectColumn) and (Column <> SelectColumn2) then
    Exit;
  Side := SideOfObject(Column);
  if (Row < 0) or (Row >= Length(FItems[Side])) then
    Exit;
  CX := (Bounds.Left + Bounds.Right) / 2;
  CY := (Bounds.Top + Bounds.Bottom) / 2;
  R := TRectF.Create(CX - 7, CY - 7, CX + 7, CY + 7);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Stroke.Kind := TBrushKind.Solid;
  Canvas.Stroke.Thickness := 1;
  if FItems[Side][Row].Selected then
  begin
    Canvas.Fill.Color := TAlphaColorRec.Dodgerblue;
    Canvas.FillRect(R, 1);
    Canvas.Stroke.Color := TAlphaColorRec.White;
    Canvas.DrawRect(R, 1);
    Canvas.DrawLine(PointF(R.Left + 3, R.Top + 7), PointF(R.Left + 6, R.Top + 10), 1);
    Canvas.DrawLine(PointF(R.Left + 6, R.Top + 10), PointF(R.Left + 11, R.Top + 4), 1);
  end
  else
  begin
    Canvas.Fill.Color := TAlphaColorRec.Null;
    Canvas.FillRect(R, 1);
    Canvas.Stroke.Color := TAlphaColorRec.Gray;
    Canvas.DrawRect(R, 1);
  end;
end;

procedure TfrmMain.ClearSelection(ASide: TExplorerSide);
var
  I: Integer;
begin
  for I := 0 to High(FItems[ASide]) do
    FItems[ASide][I].Selected := False;
end;

procedure TfrmMain.ItemsReady(const AItems: TFileItemArray; ASide: TExplorerSide);
var
  Side: TExplorerSide;
  Grid: TGrid;
begin
  if AppShuttingDown then
    Exit;
  StartupTrace('ItemsReady enter side=' + SideName(ASide) + ' count=' + IntToStr(Length(AItems)));
  Side := ASide;
  FActiveSide := Side;
  if Side = esAndroid then
  begin
    FItems[esAndroid] := AItems;
    Grid := gridAndroid;
  end
  else
  begin
    FItems[esLocal] := AItems;
    Grid := gridPc;
  end;
  InsertParentItem(Side, FItems[Side]);
  ClearSelection(Side);
  SortItems(Side);
  Grid.RowCount := Length(FItems[Side]);
  RefreshGridRows(Side);
end;

function TfrmMain.PathEdit(ASide: TExplorerSide): TEdit;
begin
  if ASide = esAndroid then
    Result := edtAndroidPath
  else
    Result := edtPcPath;
end;

function TfrmMain.BookmarkCombo(ASide: TExplorerSide): TComboBox;
begin
  if ASide = esAndroid then
    Result := cmbAndroidBookmarks
  else
    Result := cmbPcBookmarks;
end;

function TfrmMain.GridForSide(ASide: TExplorerSide): TGrid;
begin
  if ASide = esAndroid then
    Result := gridAndroid
  else
    Result := gridPc;
end;

procedure TfrmMain.RefreshGridRows(ASide: TExplorerSide);
var
  Grid: TGrid;
begin
  Grid := GridForSide(ASide);
  Grid.Model.ClearCache;
  Grid.Repaint;
end;

function TfrmMain.SideOfObject(Sender: TObject): TExplorerSide;
begin
  if (Sender = edtAndroidPath) or (Sender = cmbAndroidBookmarks) or (Sender = gridAndroid) or
     (Sender = btnAndroidUp) or (Sender = btnAndroidRoot) or (Sender = btnAndroidRefresh) or
     (Sender = btnAndroidNewFolder) or (Sender = btnAndroidAddBookmark) or
     (Sender = btnAndroidRemoveBookmark) or (Sender = btnAndroidCopy) or (Sender = btnAndroidMove) or
     (Sender = SelectColumn) or (Sender = IconColumn) or (Sender = NameColumn) or
     (Sender = SizeColumn) or (Sender = DateColumn) then
    Result := esAndroid
  else
    Result := esLocal;
end;

function TfrmMain.CurrentPath(ASide: TExplorerSide): string;
begin
  Result := PathEdit(ASide).Text;
end;

procedure TfrmMain.SetCurrentPath(ASide: TExplorerSide; const APath: string);
begin
  PathEdit(ASide).Text := APath;
  if ASide = esAndroid then
    AppSettings.AndroidPath := APath
  else
    AppSettings.LocalPath := APath;
end;

procedure TfrmMain.NavigateTo(ASide: TExplorerSide; const APath: string);
begin
  if APath = '' then
    Exit;
  SetCurrentPath(ASide, APath);
  RefreshSide(ASide);
end;

procedure TfrmMain.RefreshSide(ASide: TExplorerSide);
var
  Path: string;
  Thread: TListThread;
  Grid: TGrid;
begin
  if FBusy then
  begin
    if ASide = esAndroid then
      FPendingRefreshAndroid := True
    else
      FPendingRefreshPc := True;
    SetStatus('Refresh queued; another operation is running.');
    Exit;
  end;
  if ASide = esAndroid then
  begin
    if AppSettings.AndroidSerial = '' then
    begin
      SetStatus('No Android device detected yet.');
      Exit;
    end;
    Path := NormalizeAndroidPath(CurrentPath(ASide));
    Thread := TListThread.Create(esAndroid, Path, AppSettings.AndroidSerial);
  end
  else
  begin
    Path := NormalizeLocalPath(CurrentPath(ASide));
    Thread := TListThread.Create(esLocal, Path, '');
  end;
  SetCurrentPath(ASide, Path);
  FActiveSide := ASide;
  SetLength(FItems[ASide], 0);
  Grid := GridForSide(ASide);
  Grid.RowCount := 0;
  Grid.Repaint;
  StartThread(Thread, 'Reading folder: ' + Path);
end;

procedure TfrmMain.LoadBookmarks(ASide: TExplorerSide);
var
  Combo: TComboBox;
  List: TStringList;
  I: Integer;
begin
  Combo := BookmarkCombo(ASide);
  if ASide = esAndroid then
    List := AppSettings.AndroidBookmarks
  else
    List := AppSettings.LocalBookmarks;
  Combo.Items.Clear;
  for I := 0 to List.Count - 1 do
    Combo.Items.Add(BookmarkName(List[I]));
  Combo.ItemIndex := -1;
end;

procedure TfrmMain.AddBookmark(ASide: TExplorerSide);
var
  Path, DefaultName, Name, Value, Title, MessageText: string;
  List: TStringList;
begin
  Path := CurrentPath(ASide);
  if ASide = esAndroid then
  begin
    Path := NormalizeAndroidPath(Path);
    DefaultName := Copy(Path, LastDelimiter('/', Path) + 1, MaxInt);
    if DefaultName = '' then
      DefaultName := 'Android';
  end
  else
  begin
    Path := NormalizeLocalPath(Path);
    DefaultName := System.IOUtils.TPath.GetFileName(ExcludeTrailingPathDelimiter(Path));
    if DefaultName = '' then
      DefaultName := Path;
  end;
  Title := 'Add bookmark on ' + SideName(ASide);
  MessageText := 'Enter a name for this bookmark:' + sLineBreak + Path;
  if not TfrmConfirm.ExecuteWithInput(Self, Title, MessageText, 'Add', DefaultName, Name) then
  begin
    SetStatus('Add bookmark cancelled by user.');
    Exit;
  end;
  Name := Trim(Name);
  if Name = '' then
  begin
    SetStatus('Bookmark name cannot be empty.');
    Exit;
  end;
  if Pos('=', Name) > 0 then
  begin
    SetStatus('Bookmark name cannot contain "=".');
    Exit;
  end;
  Value := Path + '=' + Name;
  if ASide = esAndroid then
    List := AppSettings.AndroidBookmarks
  else
    List := AppSettings.LocalBookmarks;
  if List.IndexOf(Value) < 0 then
    List.Add(Value);
  SaveAppSettings;
  LoadBookmarks(ASide);
  SetStatus('Bookmark added: ' + Name);
end;

procedure TfrmMain.RemoveBookmark(ASide: TExplorerSide);
var
  Combo: TComboBox;
  List: TStringList;
begin
  Combo := BookmarkCombo(ASide);
  if ASide = esAndroid then
    List := AppSettings.AndroidBookmarks
  else
    List := AppSettings.LocalBookmarks;
  if (Combo.ItemIndex < 0) or (Combo.ItemIndex >= List.Count) then
  begin
    SetStatus('Select a bookmark first.');
    Exit;
  end;
  List.Delete(Combo.ItemIndex);
  SaveAppSettings;
  LoadBookmarks(ASide);
  SetStatus('Bookmark removed.');
end;

function TfrmMain.BookmarkPath(const AValue: string): string;
var
  P: Integer;
begin
  P := Pos('=', AValue);
  if P > 0 then
    Result := Copy(AValue, 1, P - 1)
  else
    Result := AValue;
end;

function TfrmMain.BookmarkName(const AValue: string): string;
var
  P: Integer;
begin
  P := Pos('=', AValue);
  if P > 0 then
    Result := Copy(AValue, P + 1, MaxInt)
  else
    Result := AValue;
end;

function TfrmMain.SelectedItems(ASide: TExplorerSide): TFileItemArray;
var
  I, Count: Integer;
begin
  SetLength(Result, 0);
  Count := 0;
  for I := 0 to High(FItems[ASide]) do
    if FItems[ASide][I].Selected then
      Inc(Count);
  SetLength(Result, Count);
  Count := 0;
  for I := 0 to High(FItems[ASide]) do
    if FItems[ASide][I].Selected then
    begin
      Result[Count] := FItems[ASide][I];
      Inc(Count);
    end;
end;

procedure TfrmMain.PerformCopy(AMode: TCopyMode);
var
  SourceSide, TargetSide: TExplorerSide;
  Items: TFileItemArray;
  MessageText, Verb, SourcePath, TargetPath: string;
  Thread: TCopyThread;
begin
  if FBusy then
  begin
    SetStatus('Another operation is already running.');
    Exit;
  end;
  SourceSide := FActiveSide;
  if SourceSide = esAndroid then
    TargetSide := esLocal
  else
    TargetSide := esAndroid;
  if (SourceSide = esAndroid) or (TargetSide = esAndroid) then
  begin
    if AppSettings.AndroidSerial = '' then
    begin
      SetStatus('No Android device detected yet.');
      Exit;
    end;
  end;
  Items := SelectedItems(SourceSide);
  if Length(Items) = 0 then
  begin
    SetStatus('Select at least one checkbox in the ' + SideName(SourceSide) + ' panel.');
    Exit;
  end;
  SourcePath := CurrentPath(SourceSide);
  TargetPath := CurrentPath(TargetSide);
  if AMode = cmMove then
    Verb := 'move (cut)'
  else
    Verb := 'copy';
  MessageText := 'Do you want to ' + Verb + ' ' + IntToStr(Length(Items)) + ' selected item(s)' + sLineBreak +
    'from ' + SideName(SourceSide) + ': ' + SourcePath + sLineBreak +
    'to ' + SideName(TargetSide) + ': ' + TargetPath + ' ?';
  if not TfrmConfirm.Execute(Self, 'Confirm ' + Verb, MessageText, 'Accept') then
  begin
    SetStatus(Verb + ' cancelled by user.');
    Log(Verb + ' cancelled by user');
    Exit;
  end;
  Thread := TCopyThread.Create(SourceSide, TargetSide, Items, TargetPath,
    AppSettings.AndroidSerial, AppSettings.AndroidSerial, AMode);
  FPendingRefreshAndroid := True;
  FPendingRefreshPc := True;
  StartThread(Thread, Verb + ' started');
end;

procedure TfrmMain.PerformNewFolder;
var
  Side: TExplorerSide;
  Path, Name, Title, MessageText: string;
  InvalidChar: Char;
  Thread: TMakeDirThread;
begin
  if FBusy then
  begin
    SetStatus('Another operation is already running.');
    Exit;
  end;
  Side := FActiveSide;
  if Side = esAndroid then
  begin
    if AppSettings.AndroidSerial = '' then
    begin
      SetStatus('No Android device detected yet.');
      Exit;
    end;
    Path := NormalizeAndroidPath(CurrentPath(Side));
  end
  else
    Path := NormalizeLocalPath(CurrentPath(Side));
  Title := 'New folder on ' + SideName(Side);
  MessageText := 'Enter the name of the folder to create in:' + sLineBreak + Path;
  if not TfrmConfirm.ExecuteWithInput(Self, Title, MessageText, 'Create', 'New folder', Name) then
  begin
    SetStatus('Create folder cancelled by user.');
    Log('Create folder cancelled by user');
    Exit;
  end;
  Name := Trim(Name);
  if Name = '' then
  begin
    SetStatus('Folder name cannot be empty.');
    Exit;
  end;
  if (Pos('/', Name) > 0) or (Pos('\', Name) > 0) then
  begin
    SetStatus('Folder name cannot contain path separators.');
    Exit;
  end;
  if Side = esAndroid then
  begin
    if (Name = '.') or (Name = '..') then
    begin
      SetStatus('Invalid folder name.');
      Exit;
    end;
  end
  else
  begin
    for InvalidChar in System.IOUtils.TPath.GetInvalidFileNameChars do
      if Pos(InvalidChar, Name) > 0 then
      begin
        SetStatus('Folder name contains invalid characters.');
        Exit;
      end;
  end;
  Thread := TMakeDirThread.Create(Side, Path, Name, AppSettings.AndroidSerial);
  if Side = esAndroid then
    FPendingRefreshAndroid := True
  else
    FPendingRefreshPc := True;
  StartThread(Thread, 'Creating folder: ' + Name);
end;

procedure TfrmMain.StartThread(AThread: TAppThread; const AMessage: string);
begin
  if AppShuttingDown then
    Exit;
  StartupTrace('StartThread: ' + AMessage);
  AThread.OnStatus := ThreadStatus;
  AThread.OnLog := ThreadLog;
  AThread.OnDone := ThreadDone;
  if AThread is TListThread then
    TListThread(AThread).OnItems := ItemsReady;
  FThreads.Add(AThread);
  FBusy := True;
  if FProgress = nil then
    FProgress := TfrmProgress.Create(Self);
  FProgress.OnCancel := nil;
  FProgress.OnCancel := CancelActive;
  FProgress.SetOperation(AMessage, -1);
  FProgress.Show;
  FProgress.BringToFront;
  SetStatus(AMessage);
  AThread.Start;
end;

procedure TfrmMain.ThreadStatus(const AMessage: string; AProgress: Integer);
begin
  if AppShuttingDown then
    Exit;
  StartupTrace('ThreadStatus: ' + AMessage + ' progress=' + IntToStr(AProgress));
  StartupTrace('ThreadStatus before SetStatus');
  SetStatus(AMessage);
  StartupTrace('ThreadStatus before SetOperation');
  if FProgress <> nil then
    FProgress.SetOperation(AMessage, AProgress);
  StartupTrace('ThreadStatus done');
end;

procedure TfrmMain.ThreadLog(const AMessage: string; AIsError: Boolean);
begin
  if AppShuttingDown then
    Exit;
  StartupTrace('ThreadLog error=' + BoolToStr(AIsError, True) + ': ' + AMessage);
  if AIsError then
    Log(AMessage, llError)
  else
    Log(AMessage);
end;

procedure TfrmMain.ThreadDone(AThread: TAppThread; ASuccess: Boolean; const AMessage: string);
begin
  if AppShuttingDown then
    Exit;
  StartupTrace('ThreadDone success=' + BoolToStr(ASuccess, True) + ': ' + AMessage);
  if FProgress <> nil then
  begin
    FProgress.Hide;
    FProgress.OnCancel := nil;
  end;
  FBusy := False;
  if ASuccess then
    SetStatus('Success: ' + AMessage)
  else
    SetStatus('Error: ' + AMessage);
  if FPendingRefreshAndroid and (AppSettings.AndroidSerial <> '') then
  begin
    FPendingRefreshAndroid := False;
    RefreshSide(esAndroid);
  end
  else if FPendingRefreshPc then
  begin
    FPendingRefreshPc := False;
    RefreshSide(esLocal);
  end;
end;

procedure TfrmMain.DeviceChanged(const ASerial: string; AConnected: Boolean);
begin
  if AppShuttingDown then
    Exit;
  StartupTrace('DeviceChanged connected=' + BoolToStr(AConnected, True) + ' serial=' + ASerial);
  if AConnected then
  begin
    FLastDeviceSerial := ASerial;
    AppSettings.AndroidSerial := ASerial;
    lblDevice.Text := 'Device: ' + ASerial;
    SetStatus('Android device connected: ' + ASerial);
    Log('Android device connected: ' + ASerial);
    BringToFrontNow;
    FPendingRefreshAndroid := True;
    if not FBusy then
    begin
      FPendingRefreshAndroid := False;
      RefreshSide(esAndroid);
    end;
  end
  else
  begin
    FLastDeviceSerial := '';
    AppSettings.AndroidSerial := '';
    lblDevice.Text := 'Device: not connected';
    SetStatus('Android device disconnected.');
    Log('Android device disconnected');
    SetLength(FItems[esAndroid], 0);
    gridAndroid.RowCount := 0;
  end;
end;

procedure TfrmMain.CancelActive(Sender: TObject);
var
  I: Integer;
begin
  if FThreads.Count = 0 then
  begin
    SetStatus('No active operation to cancel.');
    Exit;
  end;
  for I := 0 to FThreads.Count - 1 do
    FThreads[I].Cancel;
  SetStatus('Cancellation requested...');
  Log('Cancellation requested');
end;

procedure TfrmMain.SetStatus(const AMessage: string);
begin
  lblStatus.Text := AMessage;
end;

procedure TfrmMain.BringToFrontNow;
var
  Wnd: HWND;
begin
  BringToFront;
  if IsHandleAllocated then
  begin
    Wnd := FormToHWND(Self);
    if Wnd <> 0 then
    begin
      ShowWindow(Wnd, SW_RESTORE);
      SetForegroundWindow(Wnd);
    end;
  end;
end;

end.
