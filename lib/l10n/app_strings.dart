import 'package:flutter/material.dart';

enum AppLanguage {
  cs('CZ'),
  en('EN');

  final String shortLabel;
  const AppLanguage(this.shortLabel);

  Locale get locale =>
      this == AppLanguage.en ? const Locale('en') : const Locale('cs');
}

class AppLocaleController extends ChangeNotifier {
  AppLanguage _language;

  AppLocaleController({AppLanguage initialLanguage = AppLanguage.cs})
      : _language = initialLanguage;

  AppLanguage get language => _language;
  Locale get locale => _language.locale;
  bool get isEnglish => _language == AppLanguage.en;

  void setLanguage(AppLanguage next) {
    if (_language == next) return;
    _language = next;
    notifyListeners();
  }

  void toggle() {
    setLanguage(_language == AppLanguage.cs ? AppLanguage.en : AppLanguage.cs);
  }
}

class AppLocaleScope extends InheritedNotifier<AppLocaleController> {
  const AppLocaleScope({
    super.key,
    required AppLocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppLocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    assert(scope != null, 'AppLocaleScope not found in widget tree');
    return scope!.notifier!;
  }
}

class AppStrings {
  final AppLanguage language;

  const AppStrings(this.language);

  bool get isEn => language == AppLanguage.en;

  static AppStrings of(BuildContext context) {
    return AppStrings(AppLocaleScope.of(context).language);
  }

  // Obecně / Projekty
  String get appTitle => 'Albus Knitt';
  String get myPatternsTitle => isEn ? 'My Patterns' : 'Moje vzory';
  String get helpTooltip => isEn ? 'Help' : 'Nápověda';
  String get close => isEn ? 'Close' : 'Zavřít';
  String get cancel => isEn ? 'Cancel' : 'Zrušit';
  String get save => isEn ? 'Save' : 'Uložit';
  String get apply => isEn ? 'Apply' : 'Použít';
  String get delete => isEn ? 'Delete' : 'Smazat';
  String get add => isEn ? 'Add' : 'Přidat';
  String get clear => isEn ? 'Clear' : 'Zrušit';
  String get understood => isEn ? 'Got it' : 'Rozumím';
  String get moreActionsTooltip => isEn ? 'More actions' : 'Další akce';

  String get noProjectsYet =>
      isEn ? 'No saved patterns yet.' : 'Zatím tu nejsou žádné uložené vzory.';
  String get newPattern => isEn ? 'New pattern' : 'Nový vzor';
  String get createFirstPattern =>
      isEn ? 'Create first pattern' : 'Vytvořit první vzor';
  String get importBackupJson =>
      isEn ? 'Import backup (JSON)' : 'Importovat zálohu (JSON)';
  String get exportAllJson =>
      isEn ? 'Export all patterns (JSON)' : 'Exportovat všechny vzory (JSON)';
  String get exportSingleJson =>
      isEn ? 'Export pattern (JSON)' : 'Exportovat vzor (JSON)';
  String get rename => isEn ? 'Rename' : 'Přejmenovat';
  String get deletePattern => isEn ? 'Delete pattern' : 'Smazat vzor';
  String get createPatternAction => isEn ? 'Create repeat' : 'Vytvořit pattern';
  String get patternChip => isEn ? 'Repeat' : 'Pattern';
  String get refreshPatternAction =>
      isEn ? 'Update from source' : 'Aktualizovat podle vzoru';
  String get refreshChip => isEn ? 'Update' : 'Aktualizovat';

  String get defaultPatternName => isEn ? 'New pattern' : 'Nový vzor';
  String get patternNameLabel => isEn ? 'Pattern name' : 'Název vzoru';
  String get techniqueLabel => isEn ? 'Technique / grid' : 'Technika / tvar';
  String get widthLabel => isEn ? 'Width (stitches)' : 'Šířka (ok/stehů)';
  String get heightLabel => isEn ? 'Height (rows)' : 'Výška (řad)';
  String get create => isEn ? 'Create' : 'Vytvořit';

  String get renameDialogTitle => isEn ? 'Rename pattern' : 'Přejmenovat vzor';
  String get newNameLabel => isEn ? 'New name' : 'Nový název';

  String get nothingToExport => isEn
      ? 'There are no patterns to export yet.'
      : 'Zatím tu nejsou žádné vzory k exportu.';
  String get exportDone =>
      isEn ? 'Backup export completed.' : 'Export zálohy dokončen.';
  String backupSaved(String info) =>
      isEn ? 'Backup saved: $info' : 'Záloha uložena: $info';
  String exportFailed(Object error) =>
      isEn ? 'Export failed: $error' : 'Export se nezdařil: $error';

  String get unreadableFile => isEn
      ? 'Could not read the selected file.'
      : 'Vybraný soubor se nepodařilo přečíst.';
  String get existingPatternsFound =>
      isEn ? 'Existing patterns found' : 'Nalezeny existující vzory';
  String existingPatternsBody(int total, int duplicates) => isEn
      ? 'The file contains $total patterns, and $duplicates are already in your library. Do you want to update (overwrite) them, or add them as copies?'
      : 'V souboru je $total vzorů, z toho $duplicates už v knihovně máš. Chceš je aktualizovat (přepsat), nebo přidat jako nové kopie?';
  String get addAsCopies => isEn ? 'Add as copies' : 'Přidat jako kopie';
  String get updateExisting =>
      isEn ? 'Update existing' : 'Aktualizovat existující';
  String importSummary(int added, int updated) => isEn
      ? 'Import finished: added $added, updated $updated.'
      : 'Import hotov: přidáno $added, aktualizováno $updated.';
  String importFailed(Object error) =>
      isEn ? 'Backup import failed: $error' : 'Import zálohy selhal: $error';

  String get patternTooLargeTitle =>
      isEn ? 'Cannot create repeat' : 'Pattern nelze vytvořit';
  String patternTooLargeBody(
    String title,
    int w,
    int h,
    int maxSrc,
    int maxPat,
  ) =>
      isEn
          ? 'Pattern "$title" is $w×$h. Repeats can only be created from patterns up to $maxSrc×$maxSrc so the result stays within $maxPat×$maxPat.'
          : 'Vzor „$title“ má rozměr $w×$h. Pattern lze vytvořit pouze ze vzorů do rozměru $maxSrc×$maxSrc, aby výsledný pattern nepřesáhl $maxPat×$maxPat a zůstal přehledný.';

  String get createRepeatDialogTitle =>
      isEn ? 'Create repeat pattern' : 'Vytvořit pattern';
  String fromSourceLabel(String title, int w, int h) =>
      isEn ? 'From pattern: $title ($w×$h)' : 'Ze vzoru: $title ($w×$h)';
  String maxRepeatInfo(int maxPat, int maxX, int maxY) => isEn
      ? 'Max repeat size: $maxPat×$maxPat (max. $maxX×$maxY repeats)'
      : 'Max. rozměr patternu: $maxPat×$maxPat (max. $maxX×$maxY opakování)';
  String get repeatNameLabel => isEn ? 'Repeat name' : 'Název patternu';
  String repeatHorizontalLabel(int maxX) =>
      isEn ? 'Horizontal repeat (2×–${maxX}×):' : 'Opakování do šířky (2×–${maxX}×):';
  String repeatVerticalLabel(int maxY) =>
      isEn ? 'Vertical repeat (2×–${maxY}×):' : 'Opakování pod sebe (2×–${maxY}×):';
  String resultingSizeLabel(int w, int h) =>
      isEn ? 'Resulting size: $w × $h' : 'Výsledný rozměr: $w × $h';
  String get createRepeatButton =>
      isEn ? 'Create repeat' : 'Vytvořit pattern';
  String repeatCreatedSnack(int x, int y, String title) => isEn
      ? 'Created ${x}×$y repeat from "$title".'
      : 'Vytvořen pattern ${x}×$y ze vzoru „$title“.' ;
  String patternRefreshedSnack(String title, bool hadSource) => isEn
      ? (hadSource
          ? 'Repeat "$title" was updated from the source pattern.'
          : 'Source pattern was not found – repeat was kept standalone.')
      : (hadSource
          ? 'Pattern „$title“ byl aktualizován podle původního vzoru.'
          : 'Původní vzor už nebyl nalezen – pattern zůstal zachován samostatně.');

  String cardBookmarkLine(
    bool isPattern,
    int rx,
    int ry,
    int row1,
    int col1,
  ) =>
      isEn
          ? (isPattern
              ? 'Repeat ${rx}×$ry • r. $row1, c. $col1'
              : 'Bookmark: r. $row1, c. $col1')
          : (isPattern
              ? 'Pattern ${rx}×$ry • ř. $row1, sl. $col1'
              : 'Záložka: ř. $row1, sl. $col1');

  // Nápověda
  String get helpTitle => isEn ? 'Help & Guide' : 'Nápověda a průvodce';
  String get helpSubtitle => isEn
      ? 'Overview of tools, library management, grid adjustments, and exports.'
      : 'Přehled nástrojů, správy vzorů, úprav mřížky a exportů.';
  String get helpDialogTitle =>
      isEn ? 'Help & Guide' : 'Nápověda a průvodce';
  String get helpSecLibrary =>
      isEn ? 'Pattern Library & Backups' : 'Knihovna vzorů a zálohy';
  String get helpNewTitle => isEn ? 'New pattern' : 'Nový vzor';
  String get helpNewDesc => isEn
      ? 'Creates a blank pattern with your chosen name, grid technique, and dimensions.'
      : 'Vytvoří nový prázdný vzor se zvoleným názvem, technikou mřížky a rozměry.';
  String get helpImportTitle =>
      isEn ? 'Import backup (JSON)' : 'Importovat zálohu (JSON)';
  String get helpImportDesc => isEn
      ? 'Loads patterns from a JSON backup file and lets you add copies or update existing ones.'
      : 'Načte vzory ze záložního JSON souboru a umožní je přidat jako kopie nebo aktualizovat existující.';
  String get helpExportTitle =>
      isEn ? 'Export backup (JSON)' : 'Exportovat zálohu (JSON)';
  String get helpExportDesc => isEn
      ? 'Saves all patterns or a single pattern into a JSON backup file.'
      : 'Uloží všechny vzory nebo vybraný vzor do záložního JSON souboru.';
  String get helpRepeatTitle =>
      isEn ? 'Create & update repeat pattern' : 'Vytvoření a aktualizace patternu';
  String get helpRepeatDesc => isEn
      ? 'Tiles a pattern horizontally and vertically within allowed limits, or updates a repeat from its source pattern.'
      : 'Vytvoří opakující se pattern do šířky i pod sebe v povolených limitech nebo aktualizuje pattern podle zdrojového vzoru.';
  String get helpMenuTitle =>
      isEn ? 'Pattern actions menu' : 'Akce u vzoru';
  String get helpMenuDesc => isEn
      ? 'Rename a pattern, export it individually, generate a repeating pattern, refresh it from its source, or delete it.'
      : 'Umožní přejmenování, export jednotlivého vzoru, vytvoření opakujícího se patternu, aktualizaci nebo smazání.';
  String get helpSecTools =>
      isEn ? 'Canvas Tools' : 'Nástroje na plátně';
  String get helpPanTitle => isEn ? 'Pan' : 'Posun';
  String get helpPanDesc => isEn
      ? 'Moves and zooms the canvas without modifying cells.'
      : 'Slouží k posouvání a přibližování plátna bez úprav buněk.';
  String get helpDrawEraseTitle =>
      isEn ? 'Pencil & Eraser' : 'Tužka a guma';
  String get helpDrawEraseDesc => isEn
      ? 'Tap or drag to paint cells with the active color or clear them back to empty.'
      : 'Klepnutím nebo tažením vybarvuješ buňky aktivní barvou nebo je mažeš zpět na prázdné.';
  String get helpPickerTitle => isEn ? 'Eyedropper' : 'Kapátko';
  String get helpPickerDesc => isEn
      ? 'Picks the color from an existing cell on the grid and switches back to Pencil.'
      : 'Nabere barvu z vybraného políčka v mřížce a přepne zpět na tužku.';
  String get helpWandTitle => isEn ? 'Magic Wand' : 'Kouzelná hůlka';
  String get helpWandDesc => isEn
      ? 'Selects all cells matching the tapped color so you can recolor or erase them together.'
      : 'Označí všechna políčka se stejnou barvou pro hromadné přebarvení nebo smazání.';
  String get helpBucketTitle => isEn ? 'Paint Bucket' : 'Kbelík';
  String get helpBucketDesc => isEn
      ? 'Fills a connected area of the same color, or recolors all currently selected cells.'
      : 'Vyplní souvislou plochu stejné barvy, případně přebarví aktuální výběr.';
  String get helpShapesTitle => isEn ? 'Shapes' : 'Tvary';
  String get helpShapesDesc => isEn
      ? 'Drag on the canvas to preview and place rectangles/squares, circles, ellipses, triangles, or polygons (with adjustable side count).'
      : 'Tažením po plátně vykreslí náhled a vloží obdélník/čtverec, kruh, elipsu, trojúhelník nebo mnohoúhelník (s volbou počtu stran).';
  String get helpBookmarkTitle => isEn ? 'Bookmark' : 'Záložka';
  String get helpBookmarkDesc => isEn
      ? 'Marks or clears your current position in the grid so you can easily resume work.'
      : 'Označuje nebo zruší aktuální pozici v mřížce pro snadné navázání na práci.';
  String get helpSelectionActionsTitle =>
      isEn ? 'Selection actions' : 'Akce nad výběrem';
  String get helpSelectionActionsDesc => isEn
      ? 'When cells are selected with the Wand, quick actions let you delete the selected cells or clear the selection.'
      : 'Po označení buněk hůlkou se objeví rychlé akce pro smazání označených políček nebo zrušení výběru.';
  String get helpSecGrid =>
      isEn ? 'Grid, Colors & Symbols' : 'Mřížka, barvy a symboly';
  String get helpSecGridPalette =>
      isEn ? 'Grid, Colors & Symbols' : 'Mřížka, barvy a symboly';
  String get helpGridTypeTitle =>
      isEn ? 'Grid technique' : 'Technika mřížky';
  String get helpGridTypeDesc => isEn
      ? 'Switches between cross-stitch squares, knitting stitches, and peyote beadwork.'
      : 'Přepíná vzhled mřížky mezi výšivkou (čtverce), pletením a korálkováním (peyote).';
  String get helpTuneTitle =>
      isEn ? 'Adjust grid & colors' : 'Úprava mřížky a barev';
  String get helpTuneDesc => isEn
      ? 'Crops/expands or resamples grid dimensions (with optional aspect ratio lock and anchor) and adjusts the color count.'
      : 'Umožní ořez/rozšíření nebo přepočet rozměrů mřížky (včetně poměru stran a kotvy) a změnu počtu barev.';
  String get helpAdjustTitle =>
      isEn ? 'Adjust grid & colors' : 'Úprava mřížky a barev';
  String get helpAdjustDesc => isEn
      ? 'Crops/expands or resamples grid dimensions (with optional aspect ratio lock and anchor) and adjusts the color count.'
      : 'Umožní ořez/rozšíření nebo přepočet rozměrů mřížky (včetně poměru stran a kotvy) a změnu počtu barev.';
  String get helpMaterialsTitle =>
      isEn ? 'Materials & usage' : 'Materiály a spotřeba';
  String get helpMaterialsDesc => isEn
      ? 'Shows cell counts and percentages per color along with material codes and notes.'
      : 'Zobrazuje přehled počtu a procent políček pro jednotlivé barvy včetně kódů materiálů a poznámek.';
  String get helpPaletteEditTitle =>
      isEn ? 'Add & edit colors and symbols' : 'Přidávání a úprava barev a symbolů';
  String get helpPaletteEditDesc => isEn
      ? 'Tap + in the color bar to add a color, or long-press a color to edit its name, code, note, symbol, or RGB/swatch color.'
      : 'Tlačítkem + v paletě přidáš barvu, dlouhým stiskem barvy upravíš její název, kód, poznámku, symbol i odstín.';
  String get helpSymbolsToggleTitle =>
      isEn ? 'Symbols in cells' : 'Symboly v buňkách';
  String get helpSymbolsToggleDesc => isEn
      ? 'Toggles symbol rendering inside grid cells.' : 'Zapíná nebo vypíná zobrazování symbolů uvnitř buněk.';
  String get helpSymbolsTitle =>
      isEn ? 'Symbols in cells' : 'Symboly v buňkách';
  String get helpSymbolsDesc => isEn
      ? 'Toggles symbol rendering inside grid cells.'
      : 'Zapíná nebo vypíná zobrazování symbolů uvnitř buněk.';
  String get helpSecExportRows =>
      isEn ? 'Export, Photos & Row Tracking' : 'Export, fotky a práce s řádky';
  String get helpPdfTitle =>
      isEn ? 'Export worksheet to PDF' : 'Exportovat pracovní list do PDF';
  String get helpPdfDesc => isEn
      ? 'Generates a printable PDF worksheet with the grid and material legend.'
      : 'Vygeneruje tisknutelný PDF pracovní list se schématem mřížky a přehledem materiálů.';
  String get helpPhotoImportTitle =>
      isEn ? 'Photo to pattern' : 'Převést fotku na vzor';
  String get helpPhotoImportDesc => isEn
      ? 'Converts an image into a grid preview with configurable width, height, aspect ratio lock, color count, and technique.'
      : 'Převede vybraný obrázek do náhledu mřížky s nastavením šířky, výšky, poměru stran, počtu barev a techniky.';
  String get helpPhotoTitle =>
      isEn ? 'Photo to pattern' : 'Převést fotku na vzor';
  String get helpPhotoDesc => isEn
      ? 'Converts an image into a grid preview with configurable width, height, aspect ratio lock, color count, and technique.'
      : 'Převede vybraný obrázek do náhledu mřížky s nastavením šířky, výšky, poměru stran, počtu barev a techniky.';
  String get helpUndoRedoTitle => isEn ? 'Undo & Redo' : 'Zpět a znovu';
  String get helpUndoRedoDesc => isEn
      ? 'Steps backward or forward through recent edits in the pattern.'
      : 'Vrací nebo opakuje předchozí úpravy vzoru.';
  String get helpUndoRowsTitle =>
      isEn ? 'Undo/Redo & completed rows/columns' : 'Zpět/znovu a hotové řádky/sloupce';
  String get helpUndoRowsDesc => isEn
      ? 'Undo or redo edits, and tap row or column headers to mark finished sections.'
      : 'Vrací nebo opakuje úpravy a klepnutím na záhlaví řádků nebo sloupců označuje hotové úseky.';
  String get helpCompletedLinesTitle =>
      isEn ? 'Completed rows & columns' : 'Odškrtávání hotových řádků a sloupců';
  String get helpCompletedLinesDesc => isEn
      ? 'Tap row or column headers in the grid to mark finished sections.'
      : 'Klepnutím na záhlaví řádků nebo sloupců v mřížce si můžeš označovat již hotové úseky.';
  String get helpZoomTitle => isEn ? 'Zoom' : 'Přibližování';
  String get helpZoomDesc => isEn
      ? 'Zoom in, zoom out, or reset back to 100% using the floating zoom control or pinch/scroll gestures.'
      : 'Umožňuje přiblížení, oddálení nebo návrat na 100 % přes plovoucí ovladač zoomu či gesta.';
  String get helpSecMisc =>
      isEn ? 'More Features' : 'Další funkce';

  // Editor nástroje & tvary
  String get toolPan => isEn ? 'Pan' : 'Posun';
  String get toolDraw => isEn ? 'Pencil' : 'Tužka';
  String get toolErase => isEn ? 'Eraser' : 'Guma';
  String get toolPicker => isEn ? 'Eyedropper' : 'Kapátko';
  String get toolWand => isEn ? 'Wand' : 'Hůlka';
  String get toolBucket => isEn ? 'Bucket' : 'Kbelík';
  String get toolBookmark => isEn ? 'Bookmark' : 'Záložka';
  String get toolShape => isEn ? 'Shape' : 'Tvar';

  String get shapeRectangle =>
      isEn ? 'Rectangle / square' : 'Obdélník / čtverec';
  String get shapeCircle => isEn ? 'Circle' : 'Kruh';
  String get shapeEllipse => isEn ? 'Ellipse' : 'Elipsa';
  String get shapeTriangle => isEn ? 'Triangle' : 'Trojúhelník';
  String shapePolygon(int sides) =>
      isEn ? 'Polygon ($sides)' : 'Mnohoúhelník ($sides)';

  // Editor AppBar & akce
  String get gridTechniqueTooltip =>
      isEn ? 'Grid technique' : 'Technika mřížky';
  String get adjustGridColorsTooltip =>
      isEn ? 'Adjust grid & colors' : 'Úprava mřížky a barev';
  String get materialsUsageTooltip =>
      isEn ? 'Materials & usage' : 'Materiály a spotřeba';
  String get exportPdfTooltip =>
      isEn ? 'Export worksheet to PDF' : 'Exportovat pracovní list do PDF';
  String get photoToPatternTooltip =>
      isEn ? 'Photo to pattern' : 'Převést fotku na vzor';
  String get cellSymbolsTooltip =>
      isEn ? 'Cell symbols' : 'Symboly v buňkách';
  String get savePatternTooltip => isEn ? 'Save pattern' : 'Uložit vzor';
  String get undoTooltip => isEn ? 'Undo' : 'Zpět (Undo)';
  String get redoTooltip => isEn ? 'Redo' : 'Znovu (Redo)';

  String get zoomInTooltip => isEn ? 'Zoom in' : 'Přiblížit';
  String get zoomOutTooltip => isEn ? 'Zoom out' : 'Oddálit';
  String get zoomResetTooltip =>
      isEn ? 'Reset zoom (100%)' : 'Resetovat zoom (100 %)';

  String coordsBadge(int row1, int col1, int w, int h) =>
      isEn ? 'R$row1·C$col1 · $w×$h' : 'Ř$row1·S$col1 · $w×$h';

  String selectionLabel(int count) =>
      isEn ? 'Selection ($count)' : 'Výběr ($count)';
  String wandSelectedSnack(int count) => isEn
      ? 'Selected $count cells – recolor with Bucket or clear with Eraser.'
      : 'Vybráno $count políček – přebarvíš kbelíkem nebo smažeš gumou.';
  String pdfSavedSnack(String path) =>
      isEn ? 'PDF saved: $path' : 'PDF uloženo: $path';

  // Úprava mřížky a barev
  String get adjustDialogTitle =>
      isEn ? 'Adjust grid & colors' : 'Úprava mřížky a barev';
  String get modeCropExpand => isEn ? 'Crop / expand' : 'Ořez / rozšíření';
  String get modeResample => isEn ? 'Resolution' : 'Hrubost';
  String get modeCropExpandDesc => isEn
      ? 'Keeps existing cells 1:1 and crops or expands the canvas.'
      : 'Zachová existující buňky 1:1 a plátno ořízne nebo rozšíří.';
  String get modeResampleDesc => isEn
      ? 'Resamples the entire pattern to a coarser or finer grid.'
      : 'Přepočítá celý vzor na menší (hrubší) nebo větší (jemnější) mřížku.';
  String get anchorLabelTitle =>
      isEn ? 'Crop / expand origin' : 'Odkud oříznout / přidat';
  String anchorText(String key) {
    switch (key) {
      case 'topLeft':
        return isEn ? 'Top-left corner' : 'Horní levý roh';
      case 'topCenter':
        return isEn ? 'Top center' : 'Horní střed';
      case 'bottomLeft':
        return isEn ? 'Bottom-left corner' : 'Dolní levý roh';
      case 'bottomRight':
        return isEn ? 'Bottom-right corner' : 'Dolní pravý roh';
      case 'leftCenter':
        return isEn ? 'Left center' : 'Levý střed';
      case 'rightCenter':
        return isEn ? 'Right center' : 'Pravý střed';
      case 'center':
      default:
        return isEn ? 'Center' : 'Ze středu';
    }
  }

  String get keepAspectRatio =>
      isEn ? 'Keep aspect ratio' : 'Zachovat poměr stran';
  String get gridWidthCols => isEn ? 'Width (columns)' : 'Šířka (sloupce)';
  String paletteCountLabel(int count) =>
      isEn ? 'Colors in palette: $count' : 'Počet barev v paletě: $count';

  // Paleta & Materiály
  String get addColorSymbolTooltip =>
      isEn ? 'Add color & symbol' : 'Přidat barvu a symbol';
  String colorLongPressTooltip(String name) =>
      isEn ? '$name (long-press: edit)' : '$name (dlouhý stisk: upravit)';
  String defaultColorName(int index1) =>
      isEn ? 'Color $index1' : 'Barva $index1';
  String get fallbackColorName => isEn ? 'Color' : 'Barva';
  String get editColorDialogTitle =>
      isEn ? 'Edit color & material' : 'Upravit barvu a materiál';
  String get newColorDialogTitle =>
      isEn ? 'New color & material' : 'Nová barva a materiál';
  String get colorNameFieldLabel =>
      isEn ? 'Color / yarn / bead name' : 'Název barvy / příze / korálků';
  String get materialCodeFieldLabel => isEn
      ? 'Shade / material code (e.g. DMC 310)'
      : 'Kód odstínu / materiálu (např. DMC 310)';
  String get noteFieldLabel =>
      isEn ? 'Note (e.g. fiber, skein)' : 'Poznámka (např. složení, klubíčko)';
  String get symbolFieldLabel =>
      isEn ? 'Symbol (1–2 chars)' : 'Symbol (1–2 znaky)';
  String get quickSymbolsLabel => isEn ? 'Quick symbols:' : 'Rychlé symboly:';
  String get colorSwatchesLabel => isEn ? 'Color swatches:' : 'Vzorník barev:';
  String redSliderLabel(int val) => isEn ? 'Red (R): $val' : 'Červená (R): $val';
  String greenSliderLabel(int val) =>
      isEn ? 'Green (G): $val' : 'Zelená (G): $val';
  String blueSliderLabel(int val) => isEn ? 'Blue (B): $val' : 'Modrá (B): $val';

  String get materialsTitle =>
      isEn ? 'Materials & usage' : 'Materiály a spotřeba';
  String materialsSummary(int filled, int total, int empty) => isEn
      ? 'Filled: $filled / $total cells • Empty: $empty'
      : 'Vyplněno: $filled / $total políček • Prázdných: $empty';
  String codePrefix(String code) => isEn ? 'Code: $code' : 'Kód: $code';
  String cellCountWithPct(int count, String pct) =>
      isEn ? 'Count: $count cells ($pct%)' : 'Počet: $count políček ($pct %)';
  String get pickColorTooltip =>
      isEn ? 'Pick color in editor' : 'Vybrat barvu do editoru';
  String get editMaterialTooltip =>
      isEn ? 'Edit material' : 'Upravit materiál';
  String get deleteFromPaletteTooltip =>
      isEn ? 'Delete from palette' : 'Smazat z palety';

  // Převod fotky na vzor
  String get imageImportTitle =>
      isEn ? 'Photo to Grid' : 'Převod fotky na mřížku';
  String get useInEditorButton =>
      isEn ? 'Use in editor' : 'Použít v editoru';
  String get chooseImageButton =>
      isEn ? 'Choose image' : 'Vybrat obrázek';
  String get noImageSelected =>
      isEn ? 'No image selected yet' : 'Zatím není vybrán žádný obrázek';
  String get unreadableImageData => isEn
      ? 'Could not read data of the selected file.'
      : 'Nepodařilo se přečíst data vybraného souboru.';
  String get unreadableImageDimensions => isEn
      ? 'Could not read image dimensions.'
      : 'Nepodařilo se načíst rozměry obrázku.';
  String imageConvertError(Object error) => isEn
      ? 'Error converting image: $error'
      : 'Chyba při převodu obrázku: $error';
  String importedPatternTitle(String fileName) =>
      isEn ? 'Pattern: $fileName' : 'Vzor: $fileName';
  String get keepPhotoAspectRatio =>
      isEn ? 'Keep photo aspect ratio' : 'Zachovat poměr stran fotky';
  String get loadImageForRatio => isEn
      ? 'Load an image to calculate aspect ratio'
      : 'Načti obrázek pro výpočet poměru';
  String aspectRatioSubtitle(String ratioStr) => isEn
      ? 'Width : height ratio = $ratioStr : 1'
      : 'Poměr šířka : výška = $ratioStr : 1';
  String gridWidthStitches(int w) =>
      isEn ? 'Grid width: $w stitches' : 'Šířka mřížky: $w ok/stehů';
  String gridHeightRows(int h) =>
      isEn ? 'Grid height: $h rows' : 'Výška mřížky: $h řad';
  String colorCountSliderLabel(int count) =>
      isEn ? 'Color count: $count' : 'Počet barev: $count';
  String get selectPhotoPlaceholder => isEn
      ? 'Choose a photo or image to preview the grid.'
      : 'Vyber fotku nebo obrázek pro zobrazení náhledu mřížky.';
}