// Version du Windows App SDK ciblée par WinUI for Delphi (incluse par WinUI.Interop).
// Par défaut : Windows App SDK 2.x. Pour rester en 1.8 (postes où seul le runtime 1.8
// est installé), définir WUI_SDK18 dans les options du projet et recompiler le kit
// (paquets compris) : DLL d'amorçage de Redist\1.8, embarquée par WinUI.Bootstrap18.res.
{$IFDEF WUI_SDK18}
  /// Version majeure.mineure demandée à l'amorçage (0xMMMMNNNN)
  WINDOWSAPPSDK_RELEASE_MAJORMINOR = $00010008;
  /// Version minimale du runtime (PACKAGE_VERSION, 0 : la plus ancienne de la série)
  WINDOWSAPPSDK_MIN_VERSION = UInt64(0);
  /// Nom de la version dans les messages
  WINDOWSAPPSDK_RELEASE_NAME = '1.8';
  /// Version de la DLL d'amorçage embarquée (dossier de cache où elle est extraite)
  BOOTSTRAP_VERSION = '1.8.260222000';
{$ELSE}
  // À partir de 2.0, seul le numéro majeur compte : tout runtime 2.x installé convient
  WINDOWSAPPSDK_RELEASE_MAJORMINOR = $00020000;
  WINDOWSAPPSDK_MIN_VERSION = UInt64(0);
  WINDOWSAPPSDK_RELEASE_NAME = '2';
  BOOTSTRAP_VERSION = '2.1.0';
{$ENDIF}
  /// Page de téléchargement du runtime, citée quand l'amorçage échoue
  WINDOWSAPPSDK_DOWNLOAD_URL = 'https://learn.microsoft.com/windows/apps/windows-app-sdk/downloads';
