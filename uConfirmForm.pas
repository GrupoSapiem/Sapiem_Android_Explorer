unit uConfirmForm;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.Classes,
  System.SysUtils,
  System.UITypes,
  FMX.Controls,
  FMX.Edit,
  FMX.Forms,
  FMX.ImgList,
  FMX.Layouts,
  FMX.Platform.Win,
  FMX.StdCtrls,
  FMX.Types;

type
  TfrmConfirm = class(TForm)
    lblMessage: TLabel;
    edtValue: TEdit;
    btnAccept: TButton;
    btnCancel: TButton;
    TitleBarPanel: TLayout;
    TitleBarLabel: TLabel;
    TitleBarClose: TButton;
    procedure btnAcceptClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure TitleBarCloseClick(Sender: TObject);
  private
    FButtonImages: TImageList;
    class function ExecuteInternal(AOwner: TComponent; const ATitle, AMessage,
      AAcceptCaption, ADefaultValue: string; AShowInput: Boolean; out AValue: string): Boolean;
  public
    class function Execute(AOwner: TComponent; const ATitle, AMessage,
      AAcceptCaption: string): Boolean;
    class function ExecuteWithInput(AOwner: TComponent; const ATitle, AMessage,
      AAcceptCaption, ADefaultValue: string; out AValue: string): Boolean;
  end;

implementation

{$R *.fmx}

uses
  uIconProvider,
  uSettings;

procedure TfrmConfirm.btnAcceptClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TfrmConfirm.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TfrmConfirm.FormCreate(Sender: TObject);
begin
  TitleBarLabel.Text := Caption;
  FButtonImages := TIconProvider.CreateButtonImageList(Self, 'close', AppSettings.ThemeIndex);
  TitleBarClose.Images := FButtonImages;
  TitleBarClose.ImageIndex := 0;
  TitleBarClose.Text := '';
end;

procedure TfrmConfirm.TitleBarMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Integer(Button) <> 0 then
    Exit;
  ReleaseCapture;
  SendMessage(WindowHandleToPlatform(Handle).Wnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
end;

procedure TfrmConfirm.TitleBarCloseClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

class function TfrmConfirm.ExecuteInternal(AOwner: TComponent; const ATitle, AMessage,
  AAcceptCaption, ADefaultValue: string; AShowInput: Boolean; out AValue: string): Boolean;
var
  Form: TfrmConfirm;
begin
  AValue := ADefaultValue;
  Form := TfrmConfirm.Create(AOwner);
  try
    Form.Caption := ATitle;
    Form.TitleBarLabel.Text := ATitle;
    Form.lblMessage.Text := AMessage;
    Form.btnAccept.Text := AAcceptCaption;
    Form.edtValue.Visible := AShowInput;
    Form.edtValue.Text := ADefaultValue;
    if AShowInput then
      Form.ClientHeight := 230;
    Result := Form.ShowModal = mrOk;
    if Result then
      AValue := Form.edtValue.Text;
  finally
    Form.Free;
  end;
end;

class function TfrmConfirm.Execute(AOwner: TComponent; const ATitle, AMessage,
  AAcceptCaption: string): Boolean;
var
  Dummy: string;
begin
  Result := ExecuteInternal(AOwner, ATitle, AMessage, AAcceptCaption, '', False, Dummy);
end;

class function TfrmConfirm.ExecuteWithInput(AOwner: TComponent; const ATitle, AMessage,
  AAcceptCaption, ADefaultValue: string; out AValue: string): Boolean;
begin
  Result := ExecuteInternal(AOwner, ATitle, AMessage, AAcceptCaption, ADefaultValue, True, AValue);
end;

end.
