{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewUi;

// Textes traduits et XAML de l'interface de l'aperçu (barre d'outils, palette,
// inspecteur) : {{Nom}} dans le XAML, remplacé par LocalizeXaml dans la langue courante

interface

uses
  WinUI.Xaml.Lang;

type
  TXamlToken = record
    Token: string;
    Text: TXamlText;
  end;

const
  // textes de l'interface XAML de l'aperçu : {{Nom}} remplacé par LocalizeXaml
  XamlTokens: array[0..25] of TXamlToken = (
    (Token: '{{Toolbox}}'; Text: (EN: 'Toolbox'; FR: 'Palette'; DE: 'Toolbox'; JA: 'ツールボックス')),
    (Token: '{{ShowToolbox}}'; Text: (EN: 'Show the toolbox'; FR: 'Afficher la palette de contrôles';
      DE: 'Toolbox anzeigen'; JA: 'ツールボックスを表示')),
    (Token: '{{ToolboxTip}}'; Text: (
      EN: 'Drag a control onto the preview, or double-click it to add it to the selection.';
      FR: 'Glissez un contrôle sur l''aperçu, ou double-cliquez pour l''ajouter à la sélection.';
      DE: 'Ziehen Sie ein Steuerelement auf die Vorschau oder doppelklicken Sie, um es der Auswahl hinzuzufügen.';
      JA: 'コントロールをプレビューにドラッグするか、ダブルクリックして選択範囲に追加します。')),
    (Token: '{{Properties}}'; Text: (EN: 'Properties'; FR: 'Propriétés'; DE: 'Eigenschaften'; JA: 'プロパティ')),
    (Token: '{{Events}}'; Text: (EN: 'Events'; FR: 'Événements'; DE: 'Ereignisse'; JA: 'イベント')),
    (Token: '{{Search}}'; Text: (EN: 'Search'; FR: 'Rechercher'; DE: 'Suchen'; JA: '検索')),
    (Token: '{{GoToHandler}}'; Text: (EN: 'Create or open the handler in the code';
      FR: 'Créer ou ouvrir le gestionnaire dans le code'; DE: 'Ereignisbehandlung im Code erstellen oder öffnen';
      JA: 'コードでハンドラーを作成または開く')),
    (Token: '{{Open}}'; Text: (EN: 'Open'; FR: 'Ouvrir'; DE: 'Öffnen'; JA: '開く')),
    (Token: '{{NoFile}}'; Text: (EN: 'No file: Open, or XamlPreview.exe file.xaml';
      FR: 'Aucun fichier : Ouvrir, ou XamlPreview.exe fichier.xaml';
      DE: 'Keine Datei: Öffnen oder XamlPreview.exe datei.xaml';
      JA: 'ファイルがありません: [開く] または XamlPreview.exe file.xaml')),
    (Token: '{{Preview}}'; Text: (EN: 'Preview'; FR: 'Aperçu'; DE: 'Vorschau'; JA: 'プレビュー')),
    (Token: '{{PreviewOnly}}'; Text: (EN: 'Preview only'; FR: 'Aperçu seul'; DE: 'Nur Vorschau'; JA: 'プレビューのみ')),
    (Token: '{{Split}}'; Text: (EN: 'Split'; FR: 'Partagé'; DE: 'Geteilt'; JA: '分割')),
    (Token: '{{PreviewAndXaml}}'; Text: (EN: 'Preview and XAML'; FR: 'Aperçu et XAML';
      DE: 'Vorschau und XAML'; JA: 'プレビューと XAML')),
    (Token: '{{XamlOnly}}'; Text: (EN: 'XAML only'; FR: 'XAML seul'; DE: 'Nur XAML'; JA: 'XAML のみ')),
    (Token: '{{SideBySide}}'; Text: (EN: 'XAML next to the preview (otherwise below)';
      FR: 'XAML à côté de l''aperçu (sinon dessous)'; DE: 'XAML neben der Vorschau (sonst darunter)';
      JA: 'XAML をプレビューの横に表示 (オフの場合は下)')),
    (Token: '{{SelectTip}}'; Text: (
      EN: 'Selection: a click selects the element (Esc: its parent, Del: removes it), drag it to move it. Off: the preview is interactive.';
      FR: 'Sélection : un clic sélectionne l''élément (Échap : son parent, Suppr : le retire), glissez-le pour le déplacer. Désactivée : l''aperçu est interactif.';
      DE: 'Auswahl: ein Klick wählt das Element aus (Esc: sein übergeordnetes Element, Entf: entfernt es), ziehen zum Verschieben. Aus: die Vorschau ist interaktiv.';
      JA: '選択: クリックで要素を選択します (Esc: 親要素、Del: 削除)。ドラッグで移動します。オフ: プレビューを操作できます。')),
    (Token: '{{Selection}}'; Text: (EN: 'Selection'; FR: 'Sélection'; DE: 'Auswahl'; JA: '選択')),
    (Token: '{{ShowInspector}}'; Text: (EN: 'Show the property inspector'; FR: 'Afficher l''inspecteur de propriétés';
      DE: 'Objektinspektor anzeigen'; JA: 'プロパティ インスペクターを表示')),
    (Token: '{{Theme}}'; Text: (EN: 'Theme'; FR: 'Thème'; DE: 'Design'; JA: 'テーマ')),
    (Token: '{{System}}'; Text: (EN: 'System'; FR: 'Système'; DE: 'System'; JA: 'システム')),
    (Token: '{{Light}}'; Text: (EN: 'Light'; FR: 'Clair'; DE: 'Hell'; JA: 'ライト')),
    (Token: '{{Dark}}'; Text: (EN: 'Dark'; FR: 'Sombre'; DE: 'Dunkel'; JA: 'ダーク')),
    (Token: '{{Width}}'; Text: (EN: 'Width'; FR: 'Largeur'; DE: 'Breite'; JA: '幅')),
    (Token: '{{Window}}'; Text: (EN: 'Window'; FR: 'Fenêtre'; DE: 'Fenster'; JA: 'ウィンドウ')),
    (Token: '{{Mobile}}'; Text: (EN: 'mobile'; FR: 'mobile'; DE: 'Mobil'; JA: 'モバイル')),
    (Token: '{{Tablet}}'; Text: (EN: 'tablet'; FR: 'tablette'; DE: 'Tablet'; JA: 'タブレット')));

  sNoSelection: TXamlText = (
    EN: 'Click an element of the preview (Selection mode), or place the cursor on a tag in the editor.';
    FR: 'Cliquez un élément de l''aperçu (mode Sélection), ou placez le curseur sur une balise dans l''éditeur.';
    DE: 'Klicken Sie auf ein Element der Vorschau (Auswahlmodus) oder setzen Sie den Cursor im Editor auf ein Tag.';
    JA: 'プレビューの要素をクリックする (選択モード) か、エディターでタグにカーソルを置いてください。');
  sXamlFilter: TXamlText = (EN: 'XAML files (*.xaml)'; FR: 'Fichiers XAML (*.xaml)';
    DE: 'XAML-Dateien (*.xaml)'; JA: 'XAML ファイル (*.xaml)');
  sAllFiles: TXamlText = (EN: 'All files'; FR: 'Tous les fichiers'; DE: 'Alle Dateien'; JA: 'すべてのファイル');
  sReadFailed: TXamlText = (EN: 'Cannot read the file'; FR: 'Lecture impossible';
    DE: 'Datei kann nicht gelesen werden'; JA: 'ファイルを読み込めません');
  sPrepareFailed: TXamlText = (EN: 'Cannot prepare the XAML'; FR: 'Préparation du XAML impossible';
    DE: 'XAML kann nicht vorbereitet werden'; JA: 'XAML を準備できません');
  sLineText: TXamlText = (EN: 'Line %d: %s'; FR: 'Ligne %d : %s'; DE: 'Zeile %d: %s'; JA: '%d 行目: %s');
  sInvalidXaml: TXamlText = (EN: 'Invalid XAML - last valid rendering kept';
    FR: 'XAML invalide - dernier rendu valide conservé'; DE: 'Ungültiges XAML - letzte gültige Darstellung beibehalten';
    JA: '無効な XAML - 最後の正常な表示を保持しています');
  sLoadError: TXamlText = (EN: 'loading error'; FR: 'erreur de chargement'; DE: 'Ladefehler'; JA: '読み込みエラー');
  sNoPreview: TXamlText = (EN: 'Preview not available'; FR: 'Aperçu non disponible';
    DE: 'Vorschau nicht verfügbar'; JA: 'プレビューを表示できません');
  sNotVisualRoot: TXamlText = (
    EN: 'The root <%s> is not a visual element (ResourceDictionary, Style…).';
    FR: 'La racine <%s> n''est pas un élément visuel (ResourceDictionary, Style…).';
    DE: 'Das Stammelement <%s> ist kein visuelles Element (ResourceDictionary, Style…).';
    JA: 'ルート <%s> はビジュアル要素ではありません (ResourceDictionary、Style など)。');
  sReloaded: TXamlText = (EN: 'reloaded in %d ms'; FR: 'rechargé en %d ms'; DE: 'in %d ms neu geladen';
    JA: '%d ミリ秒で再読み込み');
  sRoot: TXamlText = (EN: 'root <%s>'; FR: 'racine <%s>'; DE: 'Stammelement <%s>'; JA: 'ルート <%s>');
  sEventsIgnored: TXamlText = (EN: '%d event handler(s) ignored in the preview';
    FR: '%d gestionnaire(s) d''événement ignoré(s) dans l''aperçu';
    DE: '%d Ereignisbehandlung(en) in der Vorschau ignoriert'; JA: 'プレビューでは %d 個のイベント ハンドラーを無視しました');
  sDesignDataInfo: TXamlText = (EN: 'design data %s'; FR: 'données de conception %s';
    DE: 'Entwurfsdaten %s'; JA: 'デザイン データ %s');
  sDesignDataNotFound: TXamlText = (EN: 'Design data not found'; FR: 'Données de conception introuvables';
    DE: 'Entwurfsdaten nicht gefunden'; JA: 'デザイン データが見つかりません');
  sDesignDataInvalid: TXamlText = (EN: 'Invalid design data: %s'; FR: 'Données de conception invalides : %s';
    DE: 'Ungültige Entwurfsdaten: %s'; JA: 'デザイン データが無効です: %s');
  sIn: TXamlText = (EN: 'in %s'; FR: 'dans %s'; DE: 'in %s'; JA: '%s 内');
  sLineFile: TXamlText = (EN: 'Line %d  -  %s'; FR: 'Ligne %d  -  %s'; DE: 'Zeile %d  -  %s'; JA: '%d 行目  -  %s');
  sWriteFailed: TXamlText = (EN: 'Cannot write the file'; FR: 'Écriture impossible';
    DE: 'Datei kann nicht geschrieben werden'; JA: 'ファイルを書き込めません');
  sInsertInto: TXamlText = (EN: 'Insert into %s'; FR: 'Insérer dans %s'; DE: 'In %s einfügen'; JA: '%s に挿入');
  sMoveInto: TXamlText = (EN: 'Move into %s'; FR: 'Déplacer dans %s'; DE: 'Nach %s verschieben'; JA: '%s に移動');
  sCell: TXamlText = (EN: 'row %0:d, column %1:d'; FR: 'ligne %0:d, colonne %1:d'; DE: 'Zeile %0:d, Spalte %1:d';
    JA: '行 %0:d、列 %1:d');
  sPosition: TXamlText = (EN: 'left %0:d, top %1:d'; FR: 'gauche %0:d, haut %1:d'; DE: 'links %0:d, oben %1:d';
    JA: '左 %0:d、上 %1:d');
  sRank: TXamlText = (EN: 'position %d'; FR: 'rang %d'; DE: 'Position %d'; JA: '%d 番目');
  sSizeInfo: TXamlText = (EN: 'Width %0:d  x  Height %1:d'; FR: 'Largeur %0:d  x  Hauteur %1:d';
    DE: 'Breite %0:d  x  Höhe %1:d'; JA: '幅 %0:d  x  高さ %1:d');
  sDesignBlocked: TXamlText = (EN: 'Fix the XAML first'; FR: 'Corrigez d''abord le XAML';
    DE: 'Korrigieren Sie zuerst das XAML'; JA: '先に XAML を修正してください');
  sDesignBlockedInfo: TXamlText = (
    EN: 'The preview shows the last valid XAML: a change made here would overwrite the current text.';
    FR: 'L''aperçu montre le dernier XAML valide : une modification faite ici écraserait le texte actuel.';
    DE: 'Die Vorschau zeigt das letzte gültige XAML: eine Änderung hier würde den aktuellen Text überschreiben.';
    JA: 'プレビューには最後の有効な XAML が表示されています。ここで変更すると現在のテキストが上書きされます。');
  sFileChanged: TXamlText = (EN: 'The file was changed on disk'; FR: 'Le fichier a changé sur le disque';
    DE: 'Die Datei wurde auf dem Datenträger geändert'; JA: 'ディスク上のファイルが変更されました');
  sFileChangedInfo: TXamlText = (
    EN: 'It is reloaded; make the change again.'; FR: 'Il est rechargé ; refaites la modification.';
    DE: 'Sie wird neu geladen; nehmen Sie die Änderung erneut vor.'; JA: '再読み込みします。もう一度変更してください。');
  sEncodingLoss: TXamlText = (
    EN: 'The text contains characters that the file encoding (%s) cannot store';
    FR: 'Le texte contient des caractères que l''encodage du fichier (%s) ne peut pas enregistrer';
    DE: 'Der Text enthält Zeichen, die die Codierung der Datei (%s) nicht speichern kann';
    JA: 'テキストに、ファイルのエンコード (%s) で保存できない文字が含まれています');

const
  // densité compacte native de WinUI (comme un inspecteur de propriétés), texte en 11
  CompactResources =
    '<Grid.Resources><ResourceDictionary><ResourceDictionary.MergedDictionaries>' +
    '<ResourceDictionary Source="ms-appx:///Microsoft.UI.Xaml/DensityStyles/Compact.xaml"/>' +
    '</ResourceDictionary.MergedDictionaries>' +
    '<Style TargetType="TextBlock"><Setter Property="FontSize" Value="11"/></Style>' +
    '<Style TargetType="TextBox"><Setter Property="FontSize" Value="11"/><Setter Property="MinHeight" Value="20"/><Setter Property="Height" Value="24"/>' +
    '<Setter Property="Padding" Value="5,1,5,1"/></Style>' +
    '<Style TargetType="ComboBox"><Setter Property="FontSize" Value="11"/><Setter Property="MinHeight" Value="20"/><Setter Property="Height" Value="24"/>' +
    '<Setter Property="Padding" Value="6,0,0,0"/></Style>' +
    '<Style TargetType="ToggleButton"><Setter Property="FontSize" Value="11"/><Setter Property="Height" Value="24"/>' +
    '<Setter Property="Padding" Value="8,0"/></Style>' +
    '</ResourceDictionary></Grid.Resources>';

  // Contenu de l'inspecteur (lié au modèle TInspector) : dans l'aperçu, ou seul dans une
  // fenêtre incrustée dans l'IDE (« Propriétés XAML »)
  InspectorBody = CompactResources +
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/>' +
    '</Grid.RowDefinitions>' +
    '<StackPanel Padding="8,4,8,3" Spacing="0">' +
    '<TextBlock Text="{Binding Title}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>' +
    '<TextBlock Text="{Binding Subtitle}" FontSize="10" TextTrimming="CharacterEllipsis"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/></StackPanel>' +
    // onglets Propriétés / Événements
    '<StackPanel Grid.Row="1" Orientation="Horizontal" Spacing="2" Margin="8,0,8,4">' +
    '<ToggleButton Content="{{Properties}}" IsChecked="{Binding PropertiesTab, Mode=TwoWay}"/>' +
    '<ToggleButton Content="{{Events}}" IsChecked="{Binding EventsTab, Mode=TwoWay}"/></StackPanel>' +
    '<TextBox Grid.Row="2" Margin="8,0,8,3" PlaceholderText="{{Search}}"' +
    ' Text="{Binding Filter, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}"/>' +
    '<ListView x:Name="props" Grid.Row="3" SelectionMode="None" ItemsSource="{Binding Rows}">' +
    '<ListView.ItemContainerStyle><Style TargetType="ListViewItem"><Setter Property="Padding" Value="4,0,6,0"/>' +
    // taille du texte des lignes : un modèle de données hérite celle de ListViewItem (14), pas les styles implicites
    '<Setter Property="FontSize" Value="11"/>' +
    '<Setter Property="MinHeight" Value="24"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/>' +
    '</Style></ListView.ItemContainerStyle>' +
    // colonnes proportionnelles : la valeur garde de la place dans une fenêtre étroite
    '<ListView.ItemTemplate><DataTemplate><Grid ColumnSpacing="4" Padding="0"><Grid.ColumnDefinitions>' +
    '<ColumnDefinition Width="8"/><ColumnDefinition Width="2*" MaxWidth="150"/><ColumnDefinition Width="3*"/><ColumnDefinition Width="Auto"/>' +
    '</Grid.ColumnDefinitions>' +
    '<TextBlock Text="{Binding Mark}" FontSize="8" VerticalAlignment="Center"' +
    ' Foreground="{ThemeResource AccentTextFillColorPrimaryBrush}"/>' +
    '<TextBlock Grid.Column="1" Text="{Binding Name}" ToolTipService.ToolTip="{Binding Info}" VerticalAlignment="Center"' +
    ' TextTrimming="CharacterEllipsis"/>' +
    '<TextBox Grid.Column="2" Text="{Binding Value, Mode=TwoWay, UpdateSourceTrigger=LostFocus}"' +
    ' Visibility="{Binding TextVisibility}"/>' +
    '<ComboBox Grid.Column="2" HorizontalAlignment="Stretch" ItemsSource="{Binding Choices}"' +
    ' SelectedIndex="{Binding ChoiceIndex, Mode=TwoWay}" Visibility="{Binding ChoiceVisibility}"/>' +
    // événement : créer ou ouvrir le gestionnaire dans le code-behind
    '<Button Grid.Column="3" Command="{Binding AllerAuCode}" Visibility="{Binding EventVisibility}" Height="24"' +
    ' Padding="6,0" ToolTipService.ToolTip="{{GoToHandler}}"><FontIcon Glyph="&#xE943;" FontSize="12"/></Button>' +
    '</Grid></DataTemplate></ListView.ItemTemplate></ListView>';

  InspectorXaml = '<Grid %s Background="{ThemeResource LayerFillColorDefaultBrush}">' + InspectorBody + '</Grid>';

  // Palette de contrôles (liée au modèle TPalette) : ListView native, éléments à glisser.
  // Corps commun au panneau de l'aperçu et à la fenêtre à part (incrustée dans l'IDE)
  PaletteBody =
    CompactResources +
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/>' +
    '</Grid.RowDefinitions>' +
    '<TextBlock Text="{{Toolbox}}" FontWeight="SemiBold" Margin="8,6,8,4" ToolTipService.ToolTip="{{ToolboxTip}}"/>' +
    '<TextBox x:Name="paletteFilter" Grid.Row="1" Margin="8,0,8,3" PlaceholderText="{{Search}}"' +
    ' Text="{Binding Filter, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}"/>' +
    '<ListView x:Name="paletteList" Grid.Row="2" ItemsSource="{Binding Items}" CanDragItems="True"' +
    ' SelectionMode="Single" ToolTipService.ToolTip="{{ToolboxTip}}">' +
    '<ListView.ItemContainerStyle><Style TargetType="ListViewItem"><Setter Property="Padding" Value="10,0,6,0"/>' +
    '<Setter Property="FontSize" Value="11"/>' +
    '<Setter Property="MinHeight" Value="24"/></Style></ListView.ItemContainerStyle>' +
    '<ListView.ItemTemplate><DataTemplate><Grid>' +
    '<TextBlock Text="{Binding Name}" Visibility="{Binding ItemVisibility}" ToolTipService.ToolTip="{Binding Tip}"' +
    ' VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>' +
    '<TextBlock Text="{Binding Name}" Visibility="{Binding HeaderVisibility}" FontWeight="SemiBold" Margin="-4,6,0,0"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '</Grid></DataTemplate></ListView.ItemTemplate></ListView>';

  PaletteXaml =
    '<Grid x:Name="palette" Grid.Column="0" Width="170" Background="{ThemeResource LayerFillColorDefaultBrush}"' +
    ' BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}" BorderThickness="0,0,1,0">' + PaletteBody + '</Grid>';

  PaletteWindowXaml = '<Grid %s Background="{ThemeResource LayerFillColorDefaultBrush}">' + PaletteBody + '</Grid>';

  // Menu contextuel du calque : commandes sur l'élément sélectionné (designCmdN : rang de
  // TXamlElementCommand ; {{CmdN}} et {{KeyN}} : libellé et raccourci, LocalizeXaml)
  DesignMenuXaml =
    '<Grid.ContextFlyout><MenuFlyout x:Name="designMenu">' +
    '<MenuFlyoutItem x:Name="designCmd0" Icon="Cut" Text="{{Cmd0}}" KeyboardAcceleratorTextOverride="{{Key0}}"/>' +
    '<MenuFlyoutItem x:Name="designCmd1" Icon="Copy" Text="{{Cmd1}}" KeyboardAcceleratorTextOverride="{{Key1}}"/>' +
    '<MenuFlyoutItem x:Name="designCmd2" Icon="Paste" Text="{{Cmd2}}" KeyboardAcceleratorTextOverride="{{Key2}}"/>' +
    '<MenuFlyoutItem x:Name="designCmd3" Text="{{Cmd3}}" KeyboardAcceleratorTextOverride="{{Key3}}"/>' +
    '<MenuFlyoutItem x:Name="designCmd4" Icon="Delete" Text="{{Cmd4}}" KeyboardAcceleratorTextOverride="{{Key4}}"/>' +
    '<MenuFlyoutSeparator/>' +
    '<MenuFlyoutItem x:Name="designCmd5" Icon="Up" Text="{{Cmd5}}" KeyboardAcceleratorTextOverride="{{Key5}}"/>' +
    '<MenuFlyoutItem x:Name="designCmd6" Text="{{Cmd6}}" KeyboardAcceleratorTextOverride="{{Key6}}">' +
    '<MenuFlyoutItem.Icon><FontIcon Glyph="&#xE74B;"/></MenuFlyoutItem.Icon></MenuFlyoutItem>' +
    '<MenuFlyoutSeparator/>' +
    '<MenuFlyoutItem x:Name="designCmd7" Text="{{Cmd7}}" KeyboardAcceleratorTextOverride="{{Key7}}"/>' +
    '</MenuFlyout></Grid.ContextFlyout>';

  // Interface de l'aperçu (elle-même du XAML)
  UIXaml =
    '<Grid %s RowSpacing="0">' +
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>' +
    '<RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
    // barre d'outils
    // une seule ligne, densité compacte : nom du fichier (chemin en info-bulle), boutons,
    // libellés à gauche des listes
    '<Grid Grid.Row="0" Padding="8,4" ColumnSpacing="6" Background="{ThemeResource LayerFillColorDefaultBrush}"' +
    ' BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}" BorderThickness="0,0,0,1">' +
    '<Grid.Resources><ResourceDictionary><ResourceDictionary.MergedDictionaries>' +
    '<ResourceDictionary Source="ms-appx:///Microsoft.UI.Xaml/DensityStyles/Compact.xaml"/>' +
    '</ResourceDictionary.MergedDictionaries>' +
    '<Style TargetType="TextBlock"><Setter Property="FontSize" Value="12"/></Style>' +
    '<Style TargetType="Button"><Setter Property="FontSize" Value="12"/><Setter Property="Height" Value="26"/>' +
    '<Setter Property="Padding" Value="8,0"/></Style>' +
    '<Style TargetType="ToggleButton"><Setter Property="FontSize" Value="12"/><Setter Property="Height" Value="26"/>' +
    '<Setter Property="Padding" Value="8,0"/></Style>' +
    '<Style TargetType="ComboBox"><Setter Property="FontSize" Value="12"/><Setter Property="Height" Value="26"/>' +
    '<Setter Property="MinHeight" Value="24"/><Setter Property="Padding" Value="8,0,0,0"/></Style>' +
    '</ResourceDictionary></Grid.Resources>' +
    '<Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/>' +
    '<ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/>' +
    '<ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/>' +
    '<ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>' +
    '<Button x:Name="btnOpen" Grid.Column="0"><StackPanel Orientation="Horizontal" Spacing="6">' +
    '<FontIcon Glyph="&#xE8E5;" FontSize="13"/><TextBlock Text="{{Open}}"/></StackPanel></Button>' +
    '<TextBlock x:Name="txtFile" Grid.Column="1" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"' +
    ' FontWeight="SemiBold" Margin="2,0,8,0" Text="{{NoFile}}"/>' +
    // vues : aperçu seul, partagé (aperçu + XAML), XAML seul ; éditeur dessous ou à côté
    '<StackPanel Grid.Column="2" Orientation="Horizontal" Spacing="2" Margin="0,0,8,0">' +
    '<ToggleButton x:Name="btnViewPreview" IsChecked="True" Content="{{Preview}}" ToolTipService.ToolTip="{{PreviewOnly}}"/>' +
    '<ToggleButton x:Name="btnViewSplit" Content="{{Split}}" ToolTipService.ToolTip="{{PreviewAndXaml}}"/>' +
    '<ToggleButton x:Name="btnViewXaml" Content="XAML" ToolTipService.ToolTip="{{XamlOnly}}"/>' +
    '<ToggleButton x:Name="btnSideBySide" ToolTipService.ToolTip="{{SideBySide}}">' +
    '<FontIcon Glyph="&#xE8A0;" FontSize="13"/></ToggleButton></StackPanel>' +
    '<StackPanel Grid.Column="3" Orientation="Horizontal" Spacing="2" Margin="0,0,6,0">' +
    '<ToggleButton x:Name="btnPalette" IsChecked="True" ToolTipService.ToolTip="{{ShowToolbox}}">' +
    '<StackPanel Orientation="Horizontal" Spacing="6"><FontIcon Glyph="&#xE71D;" FontSize="13"/>' +
    '<TextBlock Text="{{Toolbox}}"/></StackPanel></ToggleButton>' +
    '<ToggleButton x:Name="btnSelect" IsChecked="True"' +
    ' ToolTipService.ToolTip="{{SelectTip}}">' +
    '<StackPanel Orientation="Horizontal" Spacing="6"><FontIcon Glyph="&#xE8B0;" FontSize="13"/>' +
    '<TextBlock Text="{{Selection}}"/></StackPanel></ToggleButton></StackPanel>' +
    '<ToggleButton x:Name="btnProps" Grid.Column="4" IsChecked="True" Margin="0,0,8,0"' +
    ' ToolTipService.ToolTip="{{ShowInspector}}">' +
    '<StackPanel Orientation="Horizontal" Spacing="6"><FontIcon Glyph="&#xE70F;" FontSize="13"/>' +
    '<TextBlock Text="{{Properties}}"/></StackPanel></ToggleButton>' +
    '<TextBlock Grid.Column="5" Text="{{Theme}}" VerticalAlignment="Center"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '<ComboBox x:Name="cbTheme" Grid.Column="6" MinWidth="104" SelectedIndex="0" Margin="0,0,8,0">' +
    '<x:String>{{System}}</x:String><x:String>{{Light}}</x:String><x:String>{{Dark}}</x:String></ComboBox>' +
    '<TextBlock Grid.Column="7" Text="{{Width}}" VerticalAlignment="Center"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '<ComboBox x:Name="cbWidth" Grid.Column="8" MinWidth="124" SelectedIndex="0">' +
    '<x:String>{{Window}}</x:String><x:String>360 ({{Mobile}})</x:String><x:String>768 ({{Tablet}})</x:String>' +
    '<x:String>1024</x:String><x:String>1366</x:String><x:String>1920</x:String></ComboBox>' +
    '</Grid>' +
    // erreur
    '<InfoBar x:Name="info" Grid.Row="1" Severity="Error" IsClosable="False" IsOpen="False" Margin="12,8,12,0"/>' +
    '<Grid Grid.Row="2"><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/>' +
    '<ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>' +
    PaletteXaml +
    // zone de travail : aperçu, séparateur, éditeur XAML (dessous ou à côté)
    '<Grid x:Name="work" Grid.Column="1">' +
    '<Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="0"/>' +
    '</Grid.RowDefinitions><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>' +
    '<ColumnDefinition Width="0"/></Grid.ColumnDefinitions>' +
    '<Border x:Name="splitter" Grid.Row="1" Height="6" Visibility="Collapsed"' +
    ' Background="{ThemeResource CardStrokeColorDefaultBrush}"/>' +
    '<Border x:Name="editorHost" Grid.Row="2" Visibility="Collapsed"' +
    ' Background="{ThemeResource SolidBackgroundFillColorBaseBrush}"/>' +
    // aperçu, sous le calque des cadres de sélection
    '<ScrollViewer x:Name="previewArea" HorizontalScrollBarVisibility="Auto" VerticalScrollBarVisibility="Auto"' +
    ' Background="{ThemeResource SolidBackgroundFillColorBaseAltBrush}">' +
    '<Grid x:Name="stage">' +
    '<Border x:Name="host" Margin="12" Background="{ThemeResource ApplicationPageBackgroundThemeBrush}"' +
    ' BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}" BorderThickness="1" CornerRadius="4"' +
    ' HorizontalAlignment="Stretch" VerticalAlignment="Stretch"/>' +
    // calque : sélection, cible du glisser-déposer (AllowDrop), source d'un déplacement (CanDrag)
    '<Grid x:Name="overlay" Background="Transparent" AllowDrop="True" CanDrag="True">' + DesignMenuXaml +
    // Canvas : les cadres (placés par Margin) ne comptent pas dans la mise en page de
    // la scène (sinon une étiquette qui dépasse l'élargit, et ainsi de suite)
    '<Canvas>' +
    '<Rectangle x:Name="dropRect" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False"' +
    ' Stroke="{ThemeResource AccentFillColorDefaultBrush}" StrokeThickness="2" StrokeDashArray="2,2" Visibility="Collapsed">' +
    '<Rectangle.Fill><SolidColorBrush Color="{ThemeResource SystemAccentColor}" Opacity="0.12"/></Rectangle.Fill></Rectangle>' +
    '<Rectangle x:Name="dropLine" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False"' +
    ' Fill="{ThemeResource AccentFillColorDefaultBrush}" Visibility="Collapsed"/>' +
    '<Rectangle x:Name="hoverRect" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False"' +
    ' Stroke="{ThemeResource AccentFillColorDefaultBrush}" StrokeThickness="1" StrokeDashArray="3,2" Visibility="Collapsed"/>' +
    '<Rectangle x:Name="selRect" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False"' +
    ' Stroke="{ThemeResource AccentFillColorDefaultBrush}" StrokeThickness="2" Visibility="Collapsed"/>' +
    '<Border x:Name="selLabel" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False"' +
    ' Background="{ThemeResource AccentFillColorDefaultBrush}" CornerRadius="2" Padding="5,1" Visibility="Collapsed">' +
    '<TextBlock x:Name="selLabelText" FontSize="11" Foreground="{ThemeResource TextOnAccentFillColorPrimaryBrush}"/></Border>' +
    // poignées de taille (droite, bas, coin)
    '<Thumb x:Name="thumbRight" Width="8" Height="8" HorizontalAlignment="Left" VerticalAlignment="Top" Visibility="Collapsed"' +
    ' Background="{ThemeResource AccentFillColorDefaultBrush}" BorderBrush="{ThemeResource TextOnAccentFillColorPrimaryBrush}"' +
    ' BorderThickness="1"/>' +
    '<Thumb x:Name="thumbBottom" Width="8" Height="8" HorizontalAlignment="Left" VerticalAlignment="Top" Visibility="Collapsed"' +
    ' Background="{ThemeResource AccentFillColorDefaultBrush}" BorderBrush="{ThemeResource TextOnAccentFillColorPrimaryBrush}"' +
    ' BorderThickness="1"/>' +
    '<Thumb x:Name="thumbCorner" Width="8" Height="8" HorizontalAlignment="Left" VerticalAlignment="Top" Visibility="Collapsed"' +
    ' Background="{ThemeResource AccentFillColorDefaultBrush}" BorderBrush="{ThemeResource TextOnAccentFillColorPrimaryBrush}"' +
    ' BorderThickness="1"/>' +
    '</Canvas></Grid></Grid></ScrollViewer>' +
    '</Grid>' +
    // inspecteur (lié au modèle TInspector)
    '<Grid x:Name="inspector" Grid.Column="2" Width="300" Background="{ThemeResource LayerFillColorDefaultBrush}"' +
    ' BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}" BorderThickness="1,0,0,0">' +
    InspectorBody +
    '</Grid>' +
    '</Grid>' +
    // état
    '<TextBlock x:Name="txtStatus" Grid.Row="3" Margin="12,4,12,6" Style="{ThemeResource CaptionTextBlockStyle}"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '</Grid>';

  WidthPresets: array[0..5] of Double = (0, 360, 768, 1024, 1366, 1920);

/// {{Nom}} du XAML de l'interface -> texte dans la langue courante
function LocalizeXaml(const AXaml: string): string;

implementation

uses
  System.SysUtils, WinUI.Interop, WinUI.Xaml.CodeGen;

function LocalizeXaml(const AXaml: string): string;
begin
  Result := AXaml;
  for var T in XamlTokens do
    Result := Result.Replace(T.Token, WUIXmlEscape(XT(T.Text)));
  // menu des commandes : textes communs avec la Structure XAML de l'IDE
  for var C := Low(TXamlElementCommand) to High(TXamlElementCommand) do
    Result := Result.Replace('{{Cmd' + IntToStr(Ord(C)) + '}}', WUIXmlEscape(XT(XamlElementCommandTexts[C])))
      .Replace('{{Key' + IntToStr(Ord(C)) + '}}', WUIXmlEscape(XT(XamlElementCommandKeys[C])));
end;

end.
