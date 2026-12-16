program CompositionDemo;

// Couche de composition de WinUI (WinUI.Composition) : ressorts, lumière qui suit le
// pointeur, animations d'expression, images clés, profondeur et parallaxe.

uses
  Vcl.Forms,
  WinUI.App,
  CompositionMain in 'CompositionMain.pas' {frmComposition: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmComposition, frmComposition);
  Application.Run;
end.
