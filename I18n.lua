-- Idiomas do plugin. A chave é o texto em português; o que faltar cai no português.
local I18n = {}

I18n.LANGUAGES = {
	{ id = "pt", name = "Português" },
	{ id = "en", name = "English" },
	{ id = "es", name = "Español" },
	{ id = "fr", name = "Français" },
	{ id = "de", name = "Deutsch" },
}

local COLUMN = { en = 1, es = 2, fr = 3, de = 4 }
local current = "pt"

-- { inglês, espanhol, francês, alemão }
local STRINGS: { [string]: { string } } = {
	["Mapa"] = { "Map", "Mapa", "Carte", "Karte" },
	["Ajustes"] = { "Settings", "Ajustes", "Réglages", "Optionen" },
	["Favoritos"] = { "Favorites", "Favoritos", "Favoris", "Favoriten" },
	["Ajuda"] = { "Help", "Ayuda", "Aide", "Hilfe" },
	["Gerar um mapa real"] = { "Generate a real map", "Generar un mapa real", "Générer une carte réelle", "Echte Karte erzeugen" },
	["Aparência do que é gerado"] = { "Look of generated parts", "Apariencia de lo generado", "Apparence des éléments générés", "Aussehen der erzeugten Objekte" },
	["Configurações favoritas"] = { "Favorite setups", "Configuraciones favoritas", "Configurations favorites", "Lieblingseinstellungen" },
	["Documentação e créditos"] = { "Documentation and credits", "Documentación y créditos", "Documentation et crédits", "Dokumentation und Mitwirkende" },
	["Mapas reais no Roblox · v%s"] = { "Real maps in Roblox · v%s", "Mapas reales en Roblox · v%s", "Cartes réelles · v%s", "Echte Karten · v%s" },
	["Desfazer (Ctrl+Z)"] = { "Undo (Ctrl+Z)", "Deshacer (Ctrl+Z)", "Annuler (Ctrl+Z)", "Rückgängig (Strg+Z)" },
	["Refazer (Ctrl+Y)"] = { "Redo (Ctrl+Y)", "Rehacer (Ctrl+Y)", "Rétablir (Ctrl+Y)", "Wiederholen (Strg+Y)" },
	["Idioma"] = { "Language", "Idioma", "Langue", "Sprache" },
	["Aguarde a operação em andamento terminar."] = { "Wait for the current operation to finish.", "Espera a que termine la operación actual.", "Attendez la fin de l'opération en cours.", "Warte, bis der laufende Vorgang fertig ist." },
	["WorldLoader: abrir/fechar"] = { "WorldLoader: open/close", "WorldLoader: abrir/cerrar", "WorldLoader : ouvrir/fermer", "WorldLoader: öffnen/schließen" },
	["Abre ou fecha o painel do WorldLoader"] = { "Opens or closes the WorldLoader panel", "Abre o cierra el panel de WorldLoader", "Ouvre ou ferme le panneau WorldLoader", "Öffnet oder schließt das WorldLoader-Fenster" },
	["Plano"] = { "Flat", "Plano", "Plat", "Flach" },
	["Elevação"] = { "Elevation", "Elevación", "Relief", "Höhen" },
	["Terrain"] = { "Terrain", "Terrain", "Terrain", "Terrain" },
	["Somente elevação"] = { "Elevation only", "Solo elevación", "Relief seul", "Nur Höhen" },
	["Terrain do Roblox"] = { "Roblox Terrain", "Terrain de Roblox", "Terrain Roblox", "Roblox-Terrain" },
	["Sem relevo. É o único modo que gera áreas (parques, água...)."] = { "No relief. The only mode that generates areas (parks, water...).", "Sin relieve. Es el único modo que genera áreas (parques, agua...).", "Sans relief. Seul mode qui génère les zones (parcs, eau...).", "Ohne Relief. Nur dieser Modus erzeugt Flächen (Parks, Wasser...)." },
	["Relevo real nas ruas e prédios. Sem terreno e sem áreas. Download mais demorado."] = { "Real relief on roads and buildings. No ground and no areas. Slower download.", "Relieve real en calles y edificios. Sin terreno ni áreas. Descarga más lenta.", "Relief réel sur les routes et bâtiments. Sans sol ni zones. Téléchargement plus long.", "Echtes Relief für Straßen und Gebäude. Ohne Boden und Flächen. Längerer Download." },
	["Usa o Terrain nativo; ruas viram terreno. Gera só prédios e trilhos."] = { "Uses native Terrain; roads become terrain. Only buildings and rails are built.", "Usa el Terrain nativo; las calles son terreno. Solo genera edificios y vías.", "Utilise le Terrain natif ; les routes deviennent du terrain. Génère seulement bâtiments et rails.", "Nutzt das native Terrain; Straßen werden Gelände. Erzeugt nur Gebäude und Gleise." },
	["Sem nome"] = { "Unnamed", "Sin nombre", "Sans nom", "Ohne Namen" },
	["Selecione uma ou mais Parts, ou crie uma área base no passo 2."] = { "Select one or more Parts, or create a base area in step 2.", "Selecciona una o más Parts, o crea un área base en el paso 2.", "Sélectionnez une ou plusieurs Parts, ou créez une zone à l'étape 2.", "Wähle Parts aus oder erstelle in Schritt 2 eine Grundfläche." },
	["Muitas peças selecionadas: gerar em várias pode travar o Studio. O recomendado é no máximo %s por vez. Deseja continuar?"] = { "Many parts selected: generating on several may freeze Studio. At most %s at a time is recommended. Continue?", "Muchas piezas seleccionadas: generar en varias puede congelar Studio. Se recomienda un máximo de %s. ¿Continuar?", "Beaucoup de pièces sélectionnées : Studio pourrait se figer. %s au maximum recommandées. Continuer ?", "Viele Teile ausgewählt: Studio könnte einfrieren. Empfohlen sind höchstens %s. Fortfahren?" },
	["\"%s\" não é uma Part. Selecione apenas Parts."] = { "\"%s\" is not a Part. Select Parts only.", "\"%s\" no es una Part. Selecciona solo Parts.", "« %s » n'est pas une Part. Sélectionnez uniquement des Parts.", "„%s“ ist kein Part. Wähle nur Parts aus." },
	["A peça \"%s\" talvez seja pequena demais. Deseja continuar?"] = { "Part \"%s\" may be too small. Continue?", "La pieza \"%s\" puede ser demasiado pequeña. ¿Continuar?", "La pièce « %s » est peut-être trop petite. Continuer ?", "Das Teil „%s“ ist vielleicht zu klein. Fortfahren?" },
	["A peça \"%s\" precisa ter orientação 0,0,0. Ela será corrigida, mas a geração pode sair dos limites da peça. Deseja continuar?"] = { "Part \"%s\" must have orientation 0,0,0. It will be fixed, but the map may go outside the part. Continue?", "La pieza \"%s\" debe tener orientación 0,0,0. Se corregirá, pero el mapa puede salirse de la pieza. ¿Continuar?", "La pièce « %s » doit avoir l'orientation 0,0,0. Elle sera corrigée, mais la carte peut dépasser. Continuer ?", "Das Teil „%s“ braucht Orientierung 0,0,0. Es wird korrigiert, die Karte kann aber darüber hinausragen. Fortfahren?" },
	["Local"] = { "Location", "Lugar", "Lieu", "Ort" },
	["Coordenadas ou link do Google Maps / OSM"] = { "Coordinates or Google Maps / OSM link", "Coordenadas o enlace de Google Maps / OSM", "Coordonnées ou lien Google Maps / OSM", "Koordinaten oder Google-Maps-/OSM-Link" },
	["1:1 real"] = { "1:1 real", "1:1 real", "1:1 réel", "1:1 echt" },
	["Tamanho real"] = { "Real size", "Tamaño real", "Taille réelle", "Originalgröße" },
	["Escala proporcional ao personagem (0.13)"] = { "Scale matching the character (0.13)", "Escala proporcional al personaje (0.13)", "Échelle adaptée au personnage (0.13)", "Maßstab passend zur Spielfigur (0.13)" },
	["Outra"] = { "Other", "Otra", "Autre", "Andere" },
	["Digite a escala abaixo"] = { "Type the scale below", "Escribe la escala abajo", "Saisissez l'échelle ci-dessous", "Maßstab unten eingeben" },
	["Escala (vazio = 1)"] = { "Scale (empty = 1)", "Escala (vacío = 1)", "Échelle (vide = 1)", "Maßstab (leer = 1)" },
	["Área"] = { "Area", "Área", "Zone", "Bereich" },
	["Criar uma área base onde a câmera está olhando:"] = { "Create a base area where the camera is looking:", "Crear un área base donde mira la cámara:", "Créer une zone de base là où regarde la caméra :", "Grundfläche dort erstellen, wohin die Kamera schaut:" },
	["Relevo"] = { "Relief", "Relieve", "Relief", "Relief" },
	["✓ Local reconhecido: %s"] = { "✓ Location found: %s", "✓ Lugar reconocido: %s", "✓ Lieu reconnu : %s", "✓ Ort erkannt: %s" },
	["Ex.: 48.150, 17.117"] = { "E.g.: 48.150, 17.117", "Ej.: 48.150, 17.117", "Ex. : 48.150, 17.117", "Z. B.: 48.150, 17.117" },
	["✕ Não reconheci essas coordenadas"] = { "✕ Couldn't read these coordinates", "✕ No reconozco esas coordenadas", "✕ Coordonnées non reconnues", "✕ Koordinaten nicht erkannt" },
	["Nenhuma Part selecionada"] = { "No Part selected", "Ninguna Part seleccionada", "Aucune Part sélectionnée", "Kein Part ausgewählt" },
	["Selecione Parts no mapa ou crie uma abaixo."] = { "Select Parts in the place or create one below.", "Selecciona Parts en el mapa o crea una abajo.", "Sélectionnez des Parts ou créez-en une ci-dessous.", "Parts auswählen oder unten eine erstellen." },
	["≈ %s × %s m no mundo real"] = { "≈ %s × %s m in the real world", "≈ %s × %s m en el mundo real", "≈ %s × %s m dans le monde réel", "≈ %s × %s m in der echten Welt" },
	["%s Parts selecionadas"] = { "%s Parts selected", "%s Parts seleccionadas", "%s Parts sélectionnées", "%s Parts ausgewählt" },
	["Cada Part vira um pedaço do mapa."] = { "Each Part becomes a piece of the map.", "Cada Part es un trozo del mapa.", "Chaque Part devient un morceau de carte.", "Jedes Part wird ein Kartenstück." },
	[" · elevação leva ~%s min"] = { " · elevation takes ~%s min", " · la elevación tarda ~%s min", " · relief : ~%s min", " · Höhen dauern ~%s Min." },
	["Cria uma base de %s × %s studs já selecionada"] = { "Creates a selected %s × %s stud base", "Crea una base de %s × %s studs ya seleccionada", "Crée une base de %s × %s studs sélectionnée", "Erstellt eine ausgewählte Basis von %s × %s Studs" },
	["Área de %s × %s criada e selecionada."] = { "%s × %s area created and selected.", "Área de %s × %s creada y seleccionada.", "Zone de %s × %s créée et sélectionnée.", "Bereich %s × %s erstellt und ausgewählt." },
	["O histórico está vazio."] = { "History is empty.", "El historial está vacío.", "L'historique est vide.", "Der Verlauf ist leer." },
	["%s\nCoordenadas: %s\nEscala: %s, Elevação: %s"] = { "%s\nCoordinates: %s\nScale: %s, Elevation: %s", "%s\nCoordenadas: %s\nEscala: %s, Elevación: %s", "%s\nCoordonnées : %s\nÉchelle : %s, Relief : %s", "%s\nKoordinaten: %s\nMaßstab: %s, Höhen: %s" },
	["Histórico"] = { "History", "Historial", "Historique", "Verlauf" },
	["Limpar histórico"] = { "Clear history", "Borrar historial", "Effacer l'historique", "Verlauf löschen" },
	["Apagar todo o histórico?"] = { "Delete the whole history?", "¿Borrar todo el historial?", "Effacer tout l'historique ?", "Gesamten Verlauf löschen?" },
	["Histórico apagado."] = { "History deleted.", "Historial borrado.", "Historique effacé.", "Verlauf gelöscht." },
	["Reaproveite locais de downloads anteriores"] = { "Reuse places from earlier downloads", "Reutiliza lugares de descargas anteriores", "Réutiliser des lieux déjà téléchargés", "Frühere Orte wiederverwenden" },
	["Limpar campos"] = { "Clear fields", "Limpiar campos", "Vider les champs", "Felder leeren" },
	["Mundo gerado"] = { "Generated world", "Mundo generado", "Monde généré", "Erzeugte Welt" },
	["Nada gerado ainda."] = { "Nothing generated yet.", "Nada generado todavía.", "Rien n'a encore été généré.", "Noch nichts erzeugt." },
	["Desfazer"] = { "Undo", "Deshacer", "Annuler", "Zurück" },
	["Ver"] = { "View", "Ver", "Voir", "Zeigen" },
	["Enquadrar na câmera"] = { "Frame in camera", "Enfocar con la cámara", "Cadrer avec la caméra", "Mit Kamera anzeigen" },
	["Selecionar"] = { "Select", "Elegir", "Choisir", "Wählen" },
	["Selecionar no Explorer"] = { "Select in Explorer", "Seleccionar en el Explorer", "Sélectionner dans l'Explorer", "Im Explorer auswählen" },
	["Apagar esta categoria"] = { "Delete this category", "Borrar esta categoría", "Supprimer cette catégorie", "Diese Kategorie löschen" },
	["%s apagado(s)."] = { "%s deleted.", "%s eliminado.", "%s : supprimé.", "%s gelöscht." },
	["Ver tudo"] = { "View all", "Ver todo", "Tout voir", "Alles zeigen" },
	["Apagar tudo"] = { "Delete all", "Borrar todo", "Tout effacer", "Alles löschen" },
	["Mundo gerado apagado."] = { "Generated world deleted.", "Mundo generado eliminado.", "Monde généré supprimé.", "Erzeugte Welt gelöscht." },
	["Nenhum dado baixado"] = { "No data downloaded", "Sin datos descargados", "Aucune donnée téléchargée", "Keine Daten geladen" },
	["Coordenadas ausentes ou inválidas (ex.: 48.150, 17.117)."] = { "Missing or invalid coordinates (e.g. 48.150, 17.117).", "Coordenadas ausentes o inválidas (ej.: 48.150, 17.117).", "Coordonnées absentes ou invalides (ex. : 48.150, 17.117).", "Fehlende oder ungültige Koordinaten (z. B. 48.150, 17.117)." },
	["A escala deve ser um número maior que 0 (ex.: 1 ou 0.13)."] = { "Scale must be a number above 0 (e.g. 1 or 0.13).", "La escala debe ser un número mayor que 0 (ej.: 1 o 0.13).", "L'échelle doit être supérieure à 0 (ex. : 1 ou 0.13).", "Der Maßstab muss größer als 0 sein (z. B. 1 oder 0.13)." },
	["Baixando..."] = { "Downloading...", "Descargando...", "Téléchargement...", "Lädt..." },
	["● Pronto: %s · %s área(s) · escala %s"] = { "● Ready: %s · %s area(s) · scale %s", "● Listo: %s · %s área(s) · escala %s", "● Prêt : %s · %s zone(s) · échelle %s", "● Bereit: %s · %s Bereich(e) · Maßstab %s" },
	["Baixe os dados primeiro (ou use Baixar e gerar)."] = { "Download the data first (or use Download & generate).", "Descarga los datos primero (o usa Descargar y generar).", "Téléchargez d'abord les données (ou Télécharger et générer).", "Zuerst Daten laden (oder Laden & erzeugen)." },
	["Você mudou o relevo. Baixe os dados novamente."] = { "You changed the relief. Download the data again.", "Cambiaste el relieve. Vuelve a descargar los datos.", "Vous avez changé le relief. Retéléchargez les données.", "Relief geändert. Lade die Daten erneut." },
	["O módulo em EditableModules não foi encontrado ou não carregou corretamente."] = { "The module in EditableModules is missing or failed to load.", "El módulo de EditableModules no existe o no se cargó.", "Le module d'EditableModules est introuvable ou n'a pas pu être chargé.", "Das Modul in EditableModules fehlt oder lädt nicht." },
	["Gerando..."] = { "Generating...", "Generando...", "Génération...", "Erzeugen..." },
	["Gerando área %s de %s..."] = { "Generating area %s of %s...", "Generando área %s de %s...", "Génération de la zone %s sur %s...", "Erzeuge Bereich %s von %s..." },
	["Mapa gerado com sucesso! (%ss)"] = { "Map generated! (%ss)", "¡Mapa generado! (%ss)", "Carte générée ! (%ss)", "Karte erzeugt! (%ss)" },
	["Erro inesperado, veja a janela Output."] = { "Unexpected error, check the Output window.", "Error inesperado, revisa la ventana Output.", "Erreur inattendue, voir la fenêtre Output.", "Unerwarteter Fehler, siehe Output-Fenster." },
	["Baixar e gerar"] = { "Download & generate", "Descargar y generar", "Télécharger et générer", "Laden & erzeugen" },
	["Faz tudo de uma vez. Ctrl+Z desfaz."] = { "Does everything at once. Ctrl+Z undoes it.", "Hace todo de una vez. Ctrl+Z deshace.", "Fait tout d'un coup. Ctrl+Z annule.", "Alles in einem Schritt. Strg+Z macht rückgängig." },
	["Só baixar"] = { "Download only", "Solo descargar", "Télécharger", "Nur laden" },
	["Só gerar"] = { "Generate only", "Solo generar", "Générer", "Nur erzeugen" },
	["Usa os dados já baixados"] = { "Uses the downloaded data", "Usa los datos ya descargados", "Utilise les données téléchargées", "Nutzt die geladenen Daten" },
	["Favorito \"%s\" carregado."] = { "Favorite \"%s\" loaded.", "Favorito \"%s\" cargado.", "Favori « %s » chargé.", "Favorit „%s“ geladen." },
	["Novo favorito"] = { "New favorite", "Nuevo favorito", "Nouveau favori", "Neuer Favorit" },
	["Guarda local, escala, relevo e todos os ajustes."] = { "Stores location, scale, relief and all settings.", "Guarda lugar, escala, relieve y todos los ajustes.", "Enregistre lieu, échelle, relief et réglages.", "Speichert Ort, Maßstab, Relief und alle Optionen." },
	["Nome do favorito"] = { "Favorite name", "Nombre del favorito", "Nom du favori", "Name des Favoriten" },
	["Salvar configuração atual"] = { "Save current setup", "Guardar configuración actual", "Enregistrer la configuration", "Aktuelle Einstellungen speichern" },
	["Erro: dê um nome ao favorito."] = { "Error: name the favorite.", "Error: ponle nombre al favorito.", "Erreur : donnez un nom au favori.", "Fehler: Gib dem Favoriten einen Namen." },
	["Já existe o favorito \"%s\". Deseja substituir?"] = { "Favorite \"%s\" already exists. Replace it?", "Ya existe el favorito \"%s\". ¿Reemplazar?", "Le favori « %s » existe déjà. Le remplacer ?", "Favorit „%s“ existiert bereits. Ersetzen?" },
	["Favorito \"%s\" salvo!"] = { "Favorite \"%s\" saved!", "¡Favorito \"%s\" guardado!", "Favori « %s » enregistré !", "Favorit „%s“ gespeichert!" },
	["Meus favoritos"] = { "My favorites", "Mis favoritos", "Mes favoris", "Meine Favoriten" },
	["Nenhum favorito salvo ainda."] = { "No favorites saved yet.", "Aún no hay favoritos.", "Aucun favori pour l'instant.", "Noch keine Favoriten." },
	["Carregar (salvo em %s)"] = { "Load (saved %s)", "Cargar (guardado el %s)", "Charger (enregistré le %s)", "Laden (gespeichert %s)" },
	["Excluir favorito"] = { "Delete favorite", "Eliminar favorito", "Supprimer le favori", "Favorit löschen" },
	["Favorito \"%s\" excluído."] = { "Favorite \"%s\" deleted.", "Favorito \"%s\" eliminado.", "Favori « %s » supprimé.", "Favorit „%s“ gelöscht." },
	["Documentação"] = { "Documentation", "Documentación", "Documentation", "Dokumentation" },
	["Clique na caixa e copie o link (Ctrl+C)."] = { "Click the box and copy the link (Ctrl+C).", "Haz clic en la caja y copia el enlace (Ctrl+C).", "Cliquez sur le champ et copiez le lien (Ctrl+C).", "Ins Feld klicken und Link kopieren (Strg+C)." },
	["1. Permita pedidos HTTP quando o Studio pedir.\n2. Cole as coordenadas ou um link do Google Maps / OpenStreetMap.\n3. Selecione Parts ou crie uma área base.\n4. Clique em Baixar e gerar."] = { "1. Allow HTTP requests when Studio asks.\n2. Paste coordinates or a Google Maps / OpenStreetMap link.\n3. Select Parts or create a base area.\n4. Click Download & generate.", "1. Permite las peticiones HTTP cuando Studio lo pida.\n2. Pega las coordenadas o un enlace de Google Maps / OpenStreetMap.\n3. Selecciona Parts o crea un área base.\n4. Haz clic en Descargar y generar.", "1. Autorisez les requêtes HTTP quand Studio le demande.\n2. Collez des coordonnées ou un lien Google Maps / OpenStreetMap.\n3. Sélectionnez des Parts ou créez une zone.\n4. Cliquez sur Télécharger et générer.", "1. HTTP-Anfragen erlauben, wenn Studio fragt.\n2. Koordinaten oder Google-Maps-/OpenStreetMap-Link einfügen.\n3. Parts wählen oder Grundfläche erstellen.\n4. Auf Laden & erzeugen klicken." },
	["Atalhos e dicas"] = { "Shortcuts and tips", "Atajos y consejos", "Raccourcis et astuces", "Kürzel und Tipps" },
	["• Ctrl+Z desfaz e Ctrl+Y refaz.\n• Dá para definir um atalho para abrir o painel em Arquivo > Avançado > Personalizar atalhos.\n• Em Mundo gerado você enquadra, seleciona ou apaga cada categoria."] = { "• Ctrl+Z undoes and Ctrl+Y redoes.\n• You can set a shortcut to open the panel under File > Advanced > Customize Shortcuts.\n• In Generated world you can frame, select or delete each category.", "• Ctrl+Z deshace y Ctrl+Y rehace.\n• Puedes definir un atajo para abrir el panel en File > Advanced > Customize Shortcuts.\n• En Mundo generado puedes enfocar, seleccionar o borrar cada categoría.", "• Ctrl+Z annule et Ctrl+Y rétablit.\n• Définissez un raccourci pour le panneau dans File > Advanced > Customize Shortcuts.\n• Dans Monde généré, cadrez, sélectionnez ou effacez chaque catégorie.", "• Strg+Z macht rückgängig, Strg+Y wiederholt.\n• Ein Tastenkürzel für das Fenster legst du unter File > Advanced > Customize Shortcuts fest.\n• Unter Erzeugte Welt kannst du jede Kategorie anzeigen, wählen oder löschen." },
	["Créditos"] = { "Credits", "Créditos", "Crédits", "Mitwirkende" },
	["Regras de geração"] = { "Generation rules", "Reglas de generación", "Règles de génération", "Erzeugungsregeln" },
	["Prédios"] = { "Buildings", "Edificios", "Bâtiments", "Gebäude" },
	["Ruas"] = { "Roads", "Calles", "Routes", "Straßen" },
	["Trilhos"] = { "Rails", "Vías", "Rails", "Gleise" },
	["Cercas e barreiras"] = { "Fences and barriers", "Vallas y barreras", "Clôtures et barrières", "Zäune und Barrieren" },
	["Ro-Scale"] = { "Ro-Scale", "Ro-Scale", "Ro-Scale", "Ro-Scale" },
	["Dormentes Ro-Scale"] = { "Ro-Scale ties", "Traviesas Ro-Scale", "Traverses Ro-Scale", "Ro-Scale-Schwellen" },
	["Lastro Ro-Scale"] = { "Ro-Scale ballast", "Balasto Ro-Scale", "Ballast Ro-Scale", "Ro-Scale-Schotter" },
	["Alças nos trilhos"] = { "Track handles", "Tiradores en las vías", "Poignées sur les rails", "Gleisgriffe" },
	["Gerar áreas"] = { "Generate areas", "Generar áreas", "Générer les zones", "Flächen erzeugen" },
	["Modo seguro (mais lento)"] = { "Safe mode (slower)", "Modo seguro (más lento)", "Mode sûr (plus lent)", "Sicherer Modus (langsamer)" },
	["Multiplicador de elevação"] = { "Elevation multiplier", "Multiplicador de elevación", "Multiplicateur de relief", "Höhenmultiplikator" },
	["Altura da plataforma (×)"] = { "Platform height (×)", "Altura del andén (×)", "Hauteur du quai (×)", "Bahnsteighöhe (×)" },
	["Ativado"] = { "Enabled", "Activado", "Activé", "Aktiviert" },
	["Altura padrão"] = { "Default height", "Altura predeterminada", "Hauteur par défaut", "Standardhöhe" },
	["Altura por andar"] = { "Height per floor", "Altura por planta", "Hauteur par étage", "Höhe pro Etage" },
	["Cor"] = { "Color", "Color", "Couleur", "Farbe" },
	["Material"] = { "Material", "Material", "Matériau", "Material" },
	["Ruas ativadas"] = { "Roads enabled", "Calles activadas", "Routes activées", "Straßen aktiviert" },
	["Cor da rua"] = { "Road color", "Color de la calle", "Couleur de la route", "Straßenfarbe" },
	["Material da rua"] = { "Road material", "Material de la calle", "Matériau de la route", "Straßenmaterial" },
	["Calçadas ativadas"] = { "Sidewalks enabled", "Aceras activadas", "Trottoirs activés", "Gehwege aktiviert" },
	["Cor da calçada"] = { "Sidewalk color", "Color de la acera", "Couleur du trottoir", "Gehwegfarbe" },
	["Material da calçada"] = { "Sidewalk material", "Material de la acera", "Matériau du trottoir", "Gehwegmaterial" },
	["Estradas rurais"] = { "Rural roads", "Caminos rurales", "Chemins ruraux", "Feldwege" },
	["Cor da estrada rural"] = { "Rural road color", "Color del camino rural", "Couleur du chemin rural", "Feldwegfarbe" },
	["Material da estrada rural"] = { "Rural road material", "Material del camino rural", "Matériau du chemin rural", "Feldwegmaterial" },
	["Altura do lastro"] = { "Ballast height", "Altura del balasto", "Hauteur du ballast", "Schotterhöhe" },
	["Largura do lastro"] = { "Ballast width", "Ancho del balasto", "Largeur du ballast", "Schotterbreite" },
	["Cor do lastro"] = { "Ballast color", "Color del balasto", "Couleur du ballast", "Schotterfarbe" },
	["Material do lastro"] = { "Ballast material", "Material del balasto", "Matériau du ballast", "Schottermaterial" },
	["Bitola"] = { "Gauge", "Ancho de vía", "Écartement", "Spurweite" },
	["Mesh realista"] = { "Realistic mesh", "Malla realista", "Maillage réaliste", "Realistisches Mesh" },
	["Cor do trilho"] = { "Rail color", "Color del riel", "Couleur du rail", "Schienenfarbe" },
	["Material do trilho"] = { "Rail material", "Material del riel", "Matériau du rail", "Schienenmaterial" },
	["Textura do dormente"] = { "Tie texture", "Textura de traviesa", "Texture de traverse", "Schwellentextur" },
	["Dormentes 3D"] = { "3D ties", "Traviesas 3D", "Traverses 3D", "3D-Schwellen" },
	["Cor do dormente"] = { "Tie color", "Color de traviesa", "Couleur de traverse", "Schwellenfarbe" },
	["Material do dormente"] = { "Tie material", "Material de traviesa", "Matériau de traverse", "Schwellenmaterial" },
	["Altura"] = { "Height", "Altura", "Hauteur", "Höhe" },
	["Largura"] = { "Width", "Ancho", "Largeur", "Breite" },
	["Padrão"] = { "Default", "Estándar", "Par défaut", "Standard" },
	["Realista"] = { "Realistic", "Realista", "Réaliste", "Realistisch" },
	["Buscar ajuste (ex.: cor, trilho, altura)"] = { "Search settings (e.g. color, rail, height)", "Buscar ajuste (ej.: color, vía, altura)", "Chercher (ex. : couleur, rail, hauteur)", "Suchen (z. B. Farbe, Gleis, Höhe)" },
	["Aplicar este preset"] = { "Apply this preset", "Aplicar este preset", "Appliquer ce préréglage", "Diese Vorlage anwenden" },
	["Restaurar padrão"] = { "Restore defaults", "Restaurar valores", "Réinitialiser", "Zurücksetzen" },
	["Saves de propriedades"] = { "Property saves", "Guardados de propiedades", "Sauvegardes de propriétés", "Gespeicherte Eigenschaften" },
	["Nome do save"] = { "Save name", "Nombre del guardado", "Nom de la sauvegarde", "Name des Spielstands" },
	["Salvar"] = { "Save", "Guardar", "Enregistrer", "Speichern" },
	["Erro: dê um nome ao save."] = { "Error: name the save.", "Error: ponle nombre al guardado.", "Erreur : donnez un nom à la sauvegarde.", "Fehler: Gib dem Speicherstand einen Namen." },
	["Save \"%s\" criado!"] = { "Save \"%s\" created!", "¡Guardado \"%s\" creado!", "Sauvegarde « %s » créée !", "Speicherstand „%s“ erstellt!" },
	["Erro: já existe um save chamado \"%s\"."] = { "Error: a save named \"%s\" already exists.", "Error: ya existe un guardado llamado \"%s\".", "Erreur : une sauvegarde « %s » existe déjà.", "Fehler: „%s“ existiert bereits." },
	["Carregar"] = { "Load", "Cargar", "Charger", "Laden" },
	["Nenhum save de propriedades encontrado."] = { "No property saves found.", "No hay guardados de propiedades.", "Aucune sauvegarde trouvée.", "Keine Speicherstände gefunden." },
	["Save \"%s\" carregado."] = { "Save \"%s\" loaded.", "Guardado \"%s\" cargado.", "Sauvegarde « %s » chargée.", "Speicherstand „%s“ geladen." },
	["Carregar save"] = { "Load save", "Cargar guardado", "Charger une sauvegarde", "Speicherstand laden" },
	["Cancelar"] = { "Cancel", "Cancelar", "Annuler", "Abbrechen" },
	["Ocultar"] = { "Hide", "Ocultar", "Masquer", "Ausblenden" },
	["Continuar"] = { "Continue", "Continuar", "Continuer", "Weiter" },
	["Matiz"] = { "Hue", "Tono", "Teinte", "Farbton" },
	["Saturação"] = { "Saturation", "Saturación", "Saturation", "Sättigung" },
	["Brilho"] = { "Value", "Brillo", "Valeur", "Helligkeit" },
	["Vermelho"] = { "Red", "Rojo", "Rouge", "Rot" },
	["Verde"] = { "Green", "Verde", "Vert", "Grün" },
	["Azul"] = { "Blue", "Azul", "Bleu", "Blau" },
	["Ferrovias"] = { "Railways", "Ferrocarriles", "Voies ferrées", "Bahnstrecken" },
	["Cercas"] = { "Fences", "Vallas", "Clôtures", "Zäune" },
	["Uso do solo"] = { "Land use", "Uso del suelo", "Occupation du sol", "Landnutzung" },
	["Natureza"] = { "Nature", "Naturaleza", "Nature", "Natur" },
	["Lazer"] = { "Leisure", "Ocio", "Loisirs", "Freizeit" },
	["Estruturas"] = { "Structures", "Estructuras", "Structures", "Bauwerke" },
	["Outros"] = { "Other", "Otros", "Autres", "Sonstiges" },
	["Criar área"] = { "Create area", "Crear área", "Créer une zone", "Bereich erstellen" },
	["Apagar %s"] = { "Delete %s", "Borrar %s", "Supprimer %s", "%s löschen" },
	["Alinhar peças"] = { "Align parts", "Alinear piezas", "Aligner les pièces", "Teile ausrichten" },
	["Gerar mapa"] = { "Generate map", "Generar mapa", "Générer la carte", "Karte erzeugen" },
	["Menos de 1 minuto"] = { "Less than 1 minute", "Menos de 1 minuto", "Moins d'une minute", "Weniger als 1 Minute" },
	["%s min"] = { "%s min", "%s min", "%s min", "%s Min." },
	["Ruas baixadas!\nBaixando dados de elevação...\n%s/%s\nTempo restante: %s"] = { "Roads downloaded!\nDownloading elevation...\n%s/%s\nTime left: %s", "¡Calles descargadas!\nDescargando elevación...\n%s/%s\nTiempo restante: %s", "Routes téléchargées !\nTéléchargement du relief...\n%s/%s\nTemps restant : %s", "Straßen geladen!\nLade Höhendaten...\n%s/%s\nRestzeit: %s" },
	["Baixando dados das ruas..."] = { "Downloading road data...", "Descargando calles...", "Téléchargement des routes...", "Lade Straßendaten..." },
	["Não foi possível baixar as ruas. Possíveis causas:\n• Sem conexão com a internet\n• A área escolhida é grande demais\n• Muitos downloads seguidos (limite do servidor); tente em alguns minutos\n• Os pedidos HTTP não foram permitidos para este plugin"] = { "Couldn't download the roads. Possible causes:\n• No internet connection\n• The chosen area is too large\n• Too many downloads in a row (server limit); try again in a few minutes\n• HTTP requests weren't allowed for this plugin", "No se pudieron descargar las calles. Posibles causas:\n• Sin conexión a internet\n• El área es demasiado grande\n• Demasiadas descargas seguidas (límite del servidor); prueba en unos minutos\n• No se permitieron las peticiones HTTP a este plugin", "Impossible de télécharger les routes. Causes possibles :\n• Pas de connexion internet\n• La zone est trop grande\n• Trop de téléchargements à la suite (limite du serveur) ; réessayez dans quelques minutes\n• Les requêtes HTTP ne sont pas autorisées pour ce plugin", "Straßen konnten nicht geladen werden. Mögliche Ursachen:\n• Keine Internetverbindung\n• Der Bereich ist zu groß\n• Zu viele Downloads hintereinander (Serverlimit); in ein paar Minuten erneut versuchen\n• HTTP-Anfragen wurden für dieses Plugin nicht erlaubt" },
	["Dados baixados! Ruas: %ss"] = { "Data downloaded! Roads: %ss", "¡Datos descargados! Calles: %ss", "Données téléchargées ! Routes : %ss", "Daten geladen! Straßen: %ss" },
	["Ruas baixadas!\nBaixando dados de elevação..."] = { "Roads downloaded!\nDownloading elevation...", "¡Calles descargadas!\nDescargando elevación...", "Routes téléchargées !\nTéléchargement du relief...", "Straßen geladen!\nLade Höhendaten..." },
	["Não foi possível baixar a elevação. Verifique a internet e tente de novo."] = { "Couldn't download elevation. Check your connection and try again.", "No se pudo descargar la elevación. Revisa internet e inténtalo de nuevo.", "Impossible de télécharger le relief. Vérifiez la connexion et réessayez.", "Höhendaten konnten nicht geladen werden. Internet prüfen und erneut versuchen." },
	[" · Elevação: %ss"] = { " · Elevation: %ss", " · Elevación: %ss", " · Relief : %ss", " · Höhen: %ss" },
	["Início"] = { "Home", "Inicio", "Accueil", "Start" },
	["Tema"] = { "Theme", "Tema", "Thème", "Design" },
	["Claro"] = { "Light", "Claro", "Clair", "Hell" },
	["Escuro"] = { "Dark", "Oscuro", "Sombre", "Dunkel" },
	["Automático (Studio)"] = { "Automatic (Studio)", "Automático (Studio)", "Automatique (Studio)", "Automatisch (Studio)" },
	["Voltar"] = { "Back", "Volver", "Retour", "Zurück" },
	["Onde fica o seu mapa?"] = { "Where is your map?", "¿Dónde está tu mapa?", "Où se trouve votre carte ?", "Wo liegt deine Karte?" },
	["Cole as coordenadas ou um link do Google Maps."] = { "Paste coordinates or a Google Maps link.", "Pega las coordenadas o un enlace de Google Maps.", "Collez des coordonnées ou un lien Google Maps.", "Koordinaten oder Google-Maps-Link einfügen." },
	["Recentes"] = { "Recent", "Recientes", "Récents", "Zuletzt" },
	["Qual o tamanho?"] = { "What size?", "¿Qué tamaño?", "Quelle taille ?", "Wie groß?" },
	["Escolha a escala e a área do mapa."] = { "Choose the map scale and area.", "Elige la escala y el área del mapa.", "Choisissez l'échelle et la zone.", "Wähle Maßstab und Bereich." },
	["Escala"] = { "Scale", "Escala", "Échelle", "Maßstab" },
	["Como é o relevo?"] = { "What about relief?", "¿Cómo es el relieve?", "Quel relief ?", "Welches Relief?" },
	["Escolha e gere o seu mapa."] = { "Choose one and generate your map.", "Elige y genera tu mapa.", "Choisissez et générez la carte.", "Auswählen und Karte erzeugen." },
	["Resumo"] = { "Summary", "Resumen", "Résumé", "Übersicht" },
	["Arquitetura real"] = { "Real architecture", "Arquitectura real", "Architecture réelle", "Echte Architektur" },
	["Cores reais do mapa"] = { "Real map colors", "Colores reales del mapa", "Couleurs réelles de la carte", "Echte Kartenfarben" },
	["Terreno em Part (plano)"] = { "Part terrain (flat)", "Terreno en Parts (plano)", "Terrain en Parts (plat)", "Gelände aus Parts (flach)" },
	["Chão em Parts totalmente reto, com as cores do lugar (água, parques...)."] = { "Completely flat ground made of Parts, with the place's colors (water, parks...).", "Suelo de Parts totalmente plano, con los colores del lugar (agua, parques...).", "Sol en Parts entièrement plat, avec les couleurs du lieu (eau, parcs...).", "Völlig flacher Boden aus Parts in den Farben des Ortes (Wasser, Parks...)." },
	["Terreno"] = { "Terrain", "Terreno", "Terrain", "Gelände" },
	["A área tem %s m de lado. Isso demora muito e pode travar o Studio. Deseja continuar?"] = { "The area is %s m wide. This takes a long time and may freeze Studio. Continue?", "El área mide %s m de lado. Tarda mucho y puede congelar Studio. ¿Continuar?", "La zone fait %s m de côté. C'est long et Studio peut se figer. Continuer ?", "Der Bereich ist %s m breit. Das dauert lange und Studio kann einfrieren. Fortfahren?" },
	["Ocorreu um erro inesperado. Tire um print do Output."] = { "An unexpected error occurred. Take a screenshot of the Output.", "Ocurrió un error inesperado. Haz una captura del Output.", "Une erreur inattendue s'est produite. Faites une capture de la sortie.", "Ein unerwarteter Fehler ist aufgetreten. Mach einen Screenshot der Ausgabe." },
	["Feito por %s"] = { "Made by %s", "Hecho por %s", "Créé par %s", "Erstellt von %s" },
	["Inspirado em Plugin WorldLoader de KIingacgoodbadred"] = { "Inspired by the WorldLoader Plugin by KIingacgoodbadred", "Inspirado en el Plugin WorldLoader de KIingacgoodbadred", "Inspiré du plugin WorldLoader de KIingacgoodbadred", "Inspiriert vom WorldLoader-Plugin von KIingacgoodbadred" },
}

local function supported(id: any): boolean
	return id == "pt" or COLUMN[id] ~= nil
end

-- Usa o idioma salvo; na primeira vez, o idioma do Studio.
function I18n.init(plugin: Plugin)
	local saved = plugin:GetSetting("WorldLoaderPrefs")
	local language = type(saved) == "table" and type(saved.ui) == "table" and saved.ui.language
	if not supported(language) then
		local ok, locale = pcall(function()
			return game:GetService("StudioService").StudioLocaleId
		end)
		language = if ok and type(locale) == "string" then string.lower(string.sub(locale, 1, 2)) else "en"
	end
	current = if supported(language) then language :: string else "en"
end

function I18n.set(language: string)
	if supported(language) then
		current = language
	end
end

function I18n.get(): string
	return current
end

-- Traduz o texto e preenche os %s, se houver argumentos.
function I18n.t(text: string, ...: any): string
	local entry = STRINGS[text]
	local result = if current ~= "pt" and entry then entry[COLUMN[current]] else text
	if select("#", ...) == 0 then
		return result
	end
	local args = table.pack(...)
	for i = 1, args.n do
		args[i] = tostring(args[i])
	end
	return string.format(result, table.unpack(args, 1, args.n))
end

return I18n
