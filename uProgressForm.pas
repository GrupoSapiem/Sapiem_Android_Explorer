unit uProgressForm;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.Classes,
  System.SysUtils,
  System.Math,
  System.UITypes,
  FMX.Controls,
  FMX.Forms,
  FMX.ImgList,
  FMX.Layouts,
  FMX.Platform.Win,
  FMX.StdCtrls,
  FMX.Types;

type
  TfrmProgress = class(TForm)
    lblOperation: TLabel;
    ProgressBar1: TProgressBar;
    btnCancel: TButton;
    TitleBarPanel: TLayout;
    TitleBarLabel: TLabel;
    TitleBarClose: TButton;
    procedure btnCancelClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure TitleBarCloseClick(Sender: TObject);
  private
    FButtonImages: TImageList;
    FOnCancel: TNotifyEvent;
  public
    procedure SetOperation(const AMessage: string; AProgress: Integer);
    property OnCancel: TNotifyEvent read FOnCancel write FOnCancel;
  end;

implementation

{$R *.fmx}

uses
  uIconProvider,
  uSettings;

procedure TfrmProgress.btnCancelClick(Sender: TObject);
begin
  if Assigned(FOnCancel) then
    FOnCancel(Self);
end;

procedure TfrmProgress.FormCreate(Sender: TObject);
begin
  TitleBarLabel.Text := Caption;
  FButtonImages := TIconProvider.CreateButtonImageList(Self, 'close', AppSettings.ThemeIndex);
  TitleBarClose.Images := FButtonImages;
  TitleBarClose.ImageIndex := 0;
  TitleBarClose.Text := '';
end;

procedure TfrmProgress.TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Integer(Button) <> 0 then
    Exit;
  ReleaseCapture;
  SendMessage(WindowHandleToPlatform(Handle).Wnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
end;

procedure TfrmProgress.TitleBarCloseClick(Sender: TObject);
begin
  btnCancelClick(Sender);
end;

procedure TfrmProgress.SetOperation(const AMessage: string; AProgress: Integer);
begin
  lblOperation.Text := AMessage;
  if AProgress < 0 then
  begin
    ProgressBar1.Min := 0;
    ProgressBar1.Max := 100;
    ProgressBar1.Value := 0;
  end
  else
  begin
    ProgressBar1.Min := 0;
    ProgressBar1.Max := 100;
    ProgressBar1.Value := Max(0, Min(100, AProgress));
  end;
end;

end.
