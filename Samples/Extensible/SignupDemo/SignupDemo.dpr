program SignupDemo;
// Extensions WinUI for Delphi (Source\Extensible) : étapes d'un parcours
// (TWUIProgressSteps), code à usage unique (TWUICodeBox), force d'un mot de passe
// (TWUIPasswordStrength) et bouton à maintenir pour confirmer (TWUIHoldButton).
uses
  Vcl.Forms,
  WinUI.App,
  SignupMain in 'SignupMain.pas' {frmSignup: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmSignup, frmSignup);
  Application.Run;
end.
