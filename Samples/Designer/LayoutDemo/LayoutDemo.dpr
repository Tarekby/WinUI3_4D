program LayoutDemo;

// Conteneurs de mise en page WinUI : SplitView, StackPanel, ScrollBox,
// GridPanel et Flyout, posés au designer.

uses
  Vcl.Forms,
  WinUI.App,
  LayoutMain in 'LayoutMain.pas' {frmLayout: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmLayout, frmLayout);
  Application.Run;
end.
