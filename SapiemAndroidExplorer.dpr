program SapiemAndroidExplorer;

uses
  System.StartUpCopy,
  FMX.Forms,
  FMX.Objects,
  uMain in 'uMain.pas' {frmMain},
  uConfirmForm in 'uConfirmForm.pas' {frmConfirm},
  uProgressForm in 'uProgressForm.pas' {frmProgress},
  uLogForm in 'uLogForm.pas' {frmLog},
  uAppTypes in 'uAppTypes.pas',
  uLogger in 'uLogger.pas',
  uSettings in 'uSettings.pas',
  uProcessRunner in 'uProcessRunner.pas',
  uAdb in 'uAdb.pas',
  uIconProvider in 'uIconProvider.pas',
  uTheme in 'uTheme.pas',
  uWorkers in 'uWorkers.pas';

{$R *.res}
{$R Styles.res}

begin
  Application.Initialize;
  Application.CreateForm(TfrmMain, frmMain);
  Application.Run;
end.
