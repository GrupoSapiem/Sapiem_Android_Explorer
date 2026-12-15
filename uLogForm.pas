unit uLogForm;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Controls,
  FMX.Forms,
  FMX.ImgList,
  FMX.Layouts,
  FMX.Memo,
  FMX.Platform.Win,
  FMX.StdCtrls,
  FMX.Types;

type
  TfrmLog = class(TForm)
    Memo1: TMemo;
    btnRefresh: TButton;
    btnClear: TButton;
    btnClose: TButton;
    TitleBarPanel: TLayout;
    TitleBarLabel: TLabel;
    TitleBarClose: TButton;
    procedure btnRefreshClick(Sender: TObject);
    procedure btnClearClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure TitleBarCloseClick(Sender: TObject);
  private
    FButtonImages: TImageList;
    procedure RefreshLog;
  public
    procedure ShowLog;
  end;

implementation

{$R *.fmx}

uses
  uIconProvider,
  uLogger,
  uSettings;

procedure TfrmLog.btnClearClick(Sender: TObject);
begin
  ClearLog;
  RefreshLog;
end;

procedure TfrmLog.btnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmLog.FormCreate(Sender: TObject);
begin
  TitleBarLabel.Text := Caption;
  FButtonImages := TIconProvider.CreateButtonImageList(Self, 'close', AppSettings.ThemeIndex);
  TitleBarClose.Images := FButtonImages;
  TitleBarClose.ImageIndex := 0;
  TitleBarClose.Text := '';
end;

procedure TfrmLog.TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Integer(Button) <> 0 then
    Exit;
  ReleaseCapture;
  SendMessage(WindowHandleToPlatform(Handle).Wnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
end;

procedure TfrmLog.TitleBarCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmLog.btnRefreshClick(Sender: TObject);
begin
  RefreshLog;
end;

procedure TfrmLog.RefreshLog;
begin
  Memo1.Text := ReadLogTail;
  Memo1.GoToTextEnd;
end;

procedure TfrmLog.ShowLog;
begin
  RefreshLog;
  Show;
  BringToFront;
end;

end.
