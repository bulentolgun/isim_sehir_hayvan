// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get gameTitle => 'Tutti Frutti';

  @override
  String get gameSubtitle =>
      '¡Pon a prueba tu conocimiento, derrota a tu oponente!';

  @override
  String get readyButton => 'LISTO 👍';

  @override
  String get finishTurnButton => '¡ALTO!';

  @override
  String get nameTooShortError => '¡Tu nombre debe tener al menos 2 letras!';

  @override
  String get profanityNameError =>
      '¡Apodo inapropiado detectado! Por favor elige otro nombre.';

  @override
  String get connectionTimeoutError =>
      '¡Tiempo de conexión agotado! Por favor revisa tu internet.';

  @override
  String get serverConnectionError =>
      'No se pudo conectar al servidor. Inténtalo de nuevo.';

  @override
  String get defaultPlayerName => 'Jugador';

  @override
  String get menuTooltip => 'Menú';

  @override
  String get welcomeContestant => '¡Bienvenido concursante! 🎮';

  @override
  String get gameRules => 'Reglas del Juego';

  @override
  String get gameRulesSubtitle => 'Guía de puntuación y competencia';

  @override
  String get privacyPolicy => 'Política de Privacidad';

  @override
  String get privacyPolicySubtitle => 'Uso de datos y tus derechos';

  @override
  String get contactUs => 'Contáctanos';

  @override
  String get contactUsSubtitle => 'Quejas, sugerencias y soporte';

  @override
  String get versionText => 'Versión 1.0.0';

  @override
  String get lastLoggedInPlayer => 'Último jugador conectado';

  @override
  String get continueWithSamePlayer => 'Continuar con el mismo jugador';

  @override
  String get loginWithDifferentName => 'Iniciar sesión con un nombre diferente';

  @override
  String get returnToProfile => 'volver al perfil';

  @override
  String get playerNameLabel => 'Nombre del Jugador';

  @override
  String get customizeAvatar => 'Personaliza tu Avatar';

  @override
  String get chooseExpression => 'Elegir expresión:';

  @override
  String get chooseAccessory => 'Elegir accesorio:';

  @override
  String get chooseThemeColor => 'Elegir color de tema:';

  @override
  String get aiProfanityError =>
      '¡Este usuario contiene expresiones inapropiadas! Elige otro.';

  @override
  String get loginAndStart => 'Iniciar sesión y Empezar';

  @override
  String get chooseGameMode => 'ELEGIR MODO DE JUEGO';

  @override
  String get welcomePlayer => '¡Bienvenido';

  @override
  String get howToPlay => '¿Cómo te gustaría jugar?';

  @override
  String get playWithFriends => 'Jugar con Amigos (2-10 Jugadores)';

  @override
  String get findOpponent => 'Buscar Oponente (Partida Rápida)';

  @override
  String get returnToLogin => 'Volver al Inicio';

  @override
  String get scoreText => 'Puntuación';

  @override
  String get rankText => 'Rango';

  @override
  String get friendRoomTitle => 'SALA DE AMIGOS';

  @override
  String get tournamentRoundsTitle => 'RONDAS DE TORNEO';

  @override
  String friendRoomSubtitle(String playerName) {
    return '¡Bienvenido $playerName! Crea una sala e invita a tus amigos.';
  }

  @override
  String tournamentRoundsSubtitle(String playerName) {
    return '¡Bienvenido $playerName, ¿cuántas rondas quieres jugar?';
  }

  @override
  String get createRoomButton => 'Crear Sala (2-10 Jugadores)';

  @override
  String get joinWithCodeButton => 'Unirse con Código';

  @override
  String get quickMatch => 'Partida Rápida';

  @override
  String get standardLeague => 'Liga Estándar';

  @override
  String get marathonGiants => 'Gigantes de Maratón';

  @override
  String get goBackButton => 'Regresar';

  @override
  String get roundText => 'RONDA';

  @override
  String get searchingOpponent => 'Buscando oponente';

  @override
  String get waitingForOpponent => 'Esperando oponente...';

  @override
  String get matchFound => '¡Oponente encontrado!';

  @override
  String get timeText => 'Tiempo';

  @override
  String get roomClosedOrNotFound => 'Sala cerrada o no encontrada.';

  @override
  String get gameRoom => 'Sala de Juego';

  @override
  String get roomCode => 'CÓDIGO DE SALA';

  @override
  String get copyButton => 'Copiar';

  @override
  String get roomCodeCopied => '¡Código de sala copiado!';

  @override
  String get inviteFriend => 'Invitar Amigo';

  @override
  String get joinedPlayers => 'Jugadores Unidos';

  @override
  String get youText => 'Tú';

  @override
  String get leaveButton => 'Salir';

  @override
  String get startGameButton => 'Iniciar Juego';

  @override
  String get enterRoomCode => 'Ingresar Código';

  @override
  String get cancelButton => 'Cancelar';

  @override
  String get joinButton => 'Unirse';

  @override
  String get roomFullError => '¡La sala está llena (Máximo 10 jugadores)!';

  @override
  String get roomNotFoundError => '¡Sala no encontrada!';

  @override
  String get rulesPageTitle => '📜 Reglas del Juego';

  @override
  String get rule1Title => '1. La Regla de la Letra';

  @override
  String get rule1Desc =>
      'Se elige una letra al azar al inicio de cada ronda. Todas tus palabras deben comenzar con esta letra.';

  @override
  String get rule2Title => '2. Puntuación por Categoría';

  @override
  String get rule2Desc =>
      '• Si ambos jugadores escriben la misma palabra correcta: 5 Puntos\n• Si los jugadores escriben palabras correctas diferentes: 10 Puntos\n• Si solo un jugador escribe una palabra correcta: 20 Puntos\n• Palabra correcta más larga: +2 Puntos de Bonificación\n• El ganador de la partida recibe +100 Puntos.';

  @override
  String get rule3Title => '3. Terminar Antes y Regla de 20 Segundos';

  @override
  String get rule3Desc =>
      'Puedes pulsar \'TERMINAR RONDA\' cuando completes al menos 5 categorías. El temporizador baja instantáneamente a 20 segundos y ganas un Bono de Tiempo de +10 al final de la ronda.';

  @override
  String get rule4Title => '4. 🏆 Bono de Victoria al Final';

  @override
  String get rule4Desc =>
      '• Cuando termina la partida, se añade un Bono de Victoria de +100 a la puntuación general y tabla de clasificación del ganador.\n• En caso de empate, no se añaden los +100 extra; solo los puntos base de la partida se reflejan en la puntuación general.';

  @override
  String get rule5Title => '5. Palabras Válidas';

  @override
  String get rule5Desc =>
      'Solo se aceptan palabras reales y concretas en las categorías de Objeto, Animal, Planta y País. Las palabras abstractas o inválidas según el diccionario oficial no puntuarán.';

  @override
  String get understoodButton => 'ENTENDIDO, VOLVER AL JUEGO 👍';

  @override
  String get contactUsTitle => 'Contáctanos';

  @override
  String get feedbackSuccess =>
      'Tu comentario se ha enviado correctamente. ¡Gracias! 🎉';

  @override
  String get feedbackError => 'Error al enviar el mensaje:';

  @override
  String get anonymousPlayer => 'Jugador Anónimo';

  @override
  String get feedbackHeader => '¡Tu Opinión es Valiosa para Nosotros!';

  @override
  String feedbackSubtitle(String playerName) {
    return '¡Bienvenido $playerName! Puedes enviarnos quejas, sugerencias o informar errores sobre el juego.';
  }

  @override
  String get feedbackSubjectLabel => 'Asunto / Tipo de Comentario';

  @override
  String get emailLabel => 'Tu Correo (Para respuesta)';

  @override
  String get invalidEmailError => 'Por favor, introduce un correo válido.';

  @override
  String get messageLabel => 'Tu Mensaje';

  @override
  String get messageHint =>
      'Puedes escribir tus pensamientos o el problema que encontraste en detalle...';

  @override
  String get emptyMessageError => 'Por favor, escribe tu mensaje.';

  @override
  String get shortMessageError =>
      'Por favor, escribe una descripción de al menos 10 caracteres.';

  @override
  String get sendingButton => 'Enviando...';

  @override
  String get sendMessageButton => 'Enviar Mensaje';

  @override
  String get feedbackTypeSuggestion => 'Sugerencia';

  @override
  String get feedbackTypeComplaint => 'Queja';

  @override
  String get feedbackTypeBug => 'Informe de Error';

  @override
  String get feedbackTypeOther => 'Otro';

  @override
  String get cheatingWarning =>
      '¡Tu hoja fue confiscada por salir de la pantalla de juego más de 5 segundos!';

  @override
  String playerEliminatedWarning(String playerName) {
    return '⚠️ ¡$playerName fue eliminado por entregar una hoja en blanco (o desconectarse)!';
  }

  @override
  String get newHostWarning =>
      '👑 El anfitrión se fue. ¡Eres el nuevo anfitrión!';

  @override
  String get winByForfeitTitle => '¡Victoria por Abandono! 🏆';

  @override
  String get winByForfeitDesc =>
      '¡Ganaste el juego porque los demás jugadores se desconectaron!';

  @override
  String get goToResultsButton => 'Ir a Resultados';

  @override
  String get eliminatedTitle => '¡Eliminado! ❌';

  @override
  String get eliminatedDesc =>
      'Fuiste eliminado por no escribir palabras en ninguna categoría (o te desconectaste).';

  @override
  String get returnToMainMenuButton => 'Volver al Menú Principal';

  @override
  String wrongLetterWarning(String letter) {
    return '¡La palabra que introduzcas debe empezar por la letra \'$letter\'!';
  }

  @override
  String get inappropriateWordWarning => '¡Palabra inapropiada detectada!';

  @override
  String get singleNameWarning =>
      '¡Solo puedes introducir un nombre en esta sección!';

  @override
  String get connectionError => '¡Error de conexión!';

  @override
  String get checkingWords => 'Comprobando Palabras... 🚀';

  @override
  String get answersSavedWaiting =>
      '¡Respuestas guardadas! 🚀\nEsperando a otros jugadores...';

  @override
  String get noOpponent => 'Sin Oponente';

  @override
  String roundNumberLabel(int roundNo) {
    return 'RONDA $roundNo';
  }

  @override
  String get timeBonus => 'BONO DE TIEMPO';

  @override
  String get everyoneReady => ' ¡Todos listos! Avanzando...';

  @override
  String playersReady(int ready, int total) {
    return '⏳ $ready / $total Jugadores Listos';
  }

  @override
  String get waitingReady => 'ESPERANDO...';

  @override
  String seeResultsWithTimer(int time) {
    return 'VER RESULTADOS 🏆 ($time seg)';
  }

  @override
  String readyWithTimer(int time) {
    return 'ESTOY LISTO 👍 ($time seg)';
  }

  @override
  String get appTitle => 'Tutti Frutti';

  @override
  String tourProgress(int current, int total) {
    return 'Ronda: $current / $total';
  }

  @override
  String secondsLeft(int sec) {
    return '$sec seg';
  }

  @override
  String currentLetterLabel(String letter) {
    return 'Letra: $letter';
  }

  @override
  String categoryLabel(String category) {
    return 'Categoría $category';
  }

  @override
  String get typeYourWordHint => 'Escribe tu palabra aquí...';

  @override
  String get twentySecondsRule => '⚡ ¡REGLA DE 20 SEGUNDOS INICIADA!';

  @override
  String get waitingForTimeEnd => 'Esperando que termine el tiempo...';

  @override
  String get last20SecondsNoBonus => 'ÚLTIMOS 20 SEGUNDOS (SIN BONO)';

  @override
  String get finishTurnWithBonus => 'TERMINAR RONDA (+10 BONO DE TIEMPO)';

  @override
  String get finishTurnMinWords => 'TERMINAR RONDA (MÍNIMO 5 PALABRAS)';

  @override
  String get previousButton => '◄ Anterior';

  @override
  String get nextButton => 'Siguiente ►';

  @override
  String get catName => 'Nombre';

  @override
  String get catCity => 'Ciudad';

  @override
  String get catAnimal => 'Animal';

  @override
  String get catPlant => 'Planta';

  @override
  String get catObject => 'Objeto';

  @override
  String get catCountry => 'País';

  @override
  String get matchWinnerTitle => '¡ERES EL GANADOR! 🎉';

  @override
  String get matchTieTitle => '¡COMPARTISTE EL LIDERATO!';

  @override
  String get matchLoserTitle => '¡PERDISTE EL PARTIDO!';

  @override
  String get matchRankingTitle => 'CLASIFICACIÓN DEL PARTIDO';

  @override
  String get youLabel => '(Tú)';

  @override
  String get overallStatsTitle => 'TUS ESTADÍSTICAS GENERALES';

  @override
  String get overallScoreLabel => 'Puntuación General:';

  @override
  String get rankingLabel => 'Tu Rango:';

  @override
  String wentUpLabel(int diff) {
    return '(▲ Subiste $diff)';
  }

  @override
  String wentDownLabel(int diff) {
    return '(▼ Bajaste $diff)';
  }

  @override
  String get noChangeLabel => '(- Sin cambios)';

  @override
  String get returnToHomeButton => 'Volver al Inicio';

  @override
  String get pointsSuffix => 'Pts';

  @override
  String get privacyPolicyTitle => 'Política de Privacidad';

  @override
  String get privacyLastUpdate => 'Última Actualización: 9 de Agosto de 2026';

  @override
  String get privacyIntro =>
      'Esta política de privacidad explica nuestro compromiso de proteger la privacidad de nuestros jugadores. Al usar nuestra aplicación, aceptas las prácticas de procesamiento de datos descritas aquí.';

  @override
  String get privacySection1Title => '1. Datos Recopilados y Propósito';

  @override
  String get privacySection1Text =>
      '• Datos Personales: Nuestra aplicación no recopila, almacena ni solicita datos personales como correo electrónico, nombre real, número de identificación o ubicación precisa.\n\n• Apodos y Puntuaciones: Los apodos y puntuaciones se almacenan de forma segura en Firebase únicamente con fines de emparejamiento y para mostrar la clasificación.';

  @override
  String get privacySection2Title => '2. Anuncios y Terceros';

  @override
  String get privacySection2Text =>
      'Se utiliza Google AdMob para mantener la aplicación gratuita. AdMob puede usar ID de publicidad para mostrar anuncios relevantes. También usamos Firebase Crashlytics para detectar errores mediante datos anónimos.';

  @override
  String get privacySection3Title => '3. Privacidad Infantil';

  @override
  String get privacySection3Text =>
      'Nuestro juego es apto para todas las edades. No recopilamos a sabiendas datos personales de niños menores de 13 años.';

  @override
  String get privacySection4Title => '4. Seguridad y Contacto';

  @override
  String get privacySection4Text =>
      'Ningún dato recopilado se vende o comparte con fines de marketing. Si deseas que tus datos sean eliminados, contáctanos en bulentolgun75@gmail.com.';

  @override
  String get closeButton => 'Cerrar y Regresar';

  @override
  String get inviteTitle => '¡Estás invitado a jugar Basta / Tutti Frutti! 🎮';

  @override
  String get inviteBody => '¡Ven y compite!';

  @override
  String get inviteRoomCode => '📌 Código de sala:';

  @override
  String get inviteLink => '🔗 Únete ahora:';

  @override
  String get friendsButton => 'Amigos';

  @override
  String get tabMyList => 'Mi Lista';

  @override
  String get tabRequests => 'Solicitudes';

  @override
  String get tabSearch => 'Buscar';

  @override
  String get emptyFriendList =>
      'Aún no tienes amigos.\n¡Añádelos desde \'Buscar\'!';

  @override
  String get emptyRequests => 'No tienes solicitudes pendientes.';

  @override
  String get searchFriendHint => 'Escribe el nombre exacto...';

  @override
  String get searchUserButton => 'BUSCAR';

  @override
  String get cannotAddSelf => '¡No puedes enviarte una solicitud a ti mismo!';

  @override
  String get newOpponent => 'Nuevo Oponente';

  @override
  String get addButton => 'Añadir';

  @override
  String get wantsToBeFriend => 'Quiere ser tu amigo';

  @override
  String get onlineStatus => 'En línea';

  @override
  String get offlineStatus => 'Desconectado';

  @override
  String get inviteButton => 'Invitar';

  @override
  String get inviteSentText => 'ha sido invitado!';

  @override
  String get gameInviteTitle => '¡INVITACIÓN!';

  @override
  String get gameInviteBody => 'te invita a jugar!\n¿Quieres unirte?';

  @override
  String get rejectButton => 'Rechazar';

  @override
  String get acceptButton => 'Aceptar';

  @override
  String get roomExpired => '¡La sala ya no está disponible!';

  @override
  String get inviteDownloadAppStore => 'Descargar en App Store';

  @override
  String get inviteDownloadGooglePlay => 'Descargar en Google Play';

  @override
  String get inviteContinueOnWeb => 'Continuar en la web';

  @override
  String kelimeIslemPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points puntos',
      one: '1 punto',
    );
    return '$_temp0';
  }

  @override
  String kelimeIslemGainedPoints(int points) {
    return '+$points puntos';
  }

  @override
  String get kelimeIslemNumberGoal => 'Alcanza el número objetivo';

  @override
  String kelimeIslemExampleWord(String word) {
    return 'Palabra de ejemplo: $word';
  }

  @override
  String get kelimeIslemGuest => 'Invitado';

  @override
  String kelimeIslemInviteTitle(String game) {
    return '🎮 Invitación a $game';
  }

  @override
  String kelimeIslemInviteBody(String player, String game) {
    return '$player te invita a jugar a $game.';
  }

  @override
  String get kelimeIslemInviteFailed => 'No se pudo abrir la invitación.';

  @override
  String get kelimeIslemShareFailed =>
      'No se pudo compartir la invitación. Puedes copiar el código de la sala.';

  @override
  String get kelimeIslemCardSubtitle => 'Desafío de palabras y matemáticas';

  @override
  String get kelimeIslemOpenPackError =>
      'No se pudo abrir el paquete de palabras.';

  @override
  String get kelimeIslemChooseJokerLetter =>
      '★ Elige una letra para el comodín';

  @override
  String kelimeIslemNoValidWord(int points, String sampleWord) {
    return 'No se formó ninguna palabra válida ($points puntos). Palabra de ejemplo: $sampleWord';
  }

  @override
  String kelimeIslemValidWord(String word, int points) {
    return '¡Bien! «$word» es válida (+$points puntos) 🎉';
  }

  @override
  String kelimeIslemInvalidWord(int points, String word, String sampleWord) {
    return '«$word» no aparece en el diccionario ($points puntos). Palabra de ejemplo: $sampleWord';
  }

  @override
  String get kelimeIslemInvalidOperation =>
      '¡Operación no válida para estos números!';

  @override
  String kelimeIslemExactResult(int target, int points) {
    return '¡Exacto! Alcanzaste $target (+$points puntos) 🎯';
  }

  @override
  String kelimeIslemClosestResult(int result, int difference, int points) {
    return 'Resultado más cercano: $result (Diferencia: $difference → +$points puntos)';
  }

  @override
  String get kelimeIslemHeader => 'LETRAS Y NÚMEROS';

  @override
  String get kelimeIslemLongestWords => 'Palabras más largas posibles';

  @override
  String get kelimeIslemShowResults => 'VER RESULTADOS';

  @override
  String get kelimeIslemNextRoundHeader => 'SIGUIENTE RONDA';

  @override
  String get kelimeIslemWordRound => 'RONDA DE LETRAS';

  @override
  String get kelimeIslemWordHint =>
      'Toca las letras para formar una palabra ...';

  @override
  String get kelimeIslemUndo => 'Deshacer';

  @override
  String get kelimeIslemConfirmWord => 'Confirmar palabra';

  @override
  String get kelimeIslemNumberRound => 'RONDA DE NÚMEROS';

  @override
  String get kelimeIslemTarget => 'NÚMERO OBJETIVO';

  @override
  String get kelimeIslemConfirmResult => 'Confirmar resultado';

  @override
  String kelimeIslemRoundsComplete(int rounds) {
    return '¡$rounds RONDAS COMPLETADAS!';
  }

  @override
  String get kelimeIslemGuestScoreNote =>
      'La puntuación de invitado no se guarda en línea.';

  @override
  String get kelimeIslemScoreSaveFailed =>
      'No se guardó la puntuación. Inténtalo de nuevo.';

  @override
  String get kelimeIslemRetrySave => 'VOLVER A GUARDAR';

  @override
  String get kelimeIslemSoloScoreSaved => 'Guardado en individual y total ✓';

  @override
  String get kelimeIslemPlayAgain => 'JUGAR OTRA VEZ';

  @override
  String get kelimeIslemBackToMenu => 'Volver al menú';

  @override
  String get kelimeIslemWordTooShort =>
      'Forma una palabra de al menos 3 letras. Si usas el comodín, elige una letra.';

  @override
  String get kelimeIslemCheckingPack => 'Comprobando el paquete de palabras…';

  @override
  String kelimeIslemUnknownWord(String word) {
    return '❌ «$word» no aparece en el diccionario. ¡Inténtalo de nuevo!';
  }

  @override
  String get kelimeIslemSubmissionFailed =>
      'No se pudo enviar la respuesta. Inténtalo de nuevo.';

  @override
  String get kelimeIslemInvalidSubtraction =>
      'La resta debe dar un número entero positivo.';

  @override
  String kelimeIslemInvalidDivision(int dividend, int divisor) {
    return '$dividend no es divisible por $divisor sin resto.';
  }

  @override
  String kelimeIslemBoardReset(int result) {
    return 'Se limpió el tablero. Tu resultado $result sigue guardado. 📌';
  }

  @override
  String get kelimeIslemMatchResults => '🏆 RESULTADOS DE LA PARTIDA';

  @override
  String get kelimeIslemRoomPackError =>
      'No se pudo verificar el paquete de palabras de la sala.';

  @override
  String kelimeIslemSubmittedCount(int submitted, int total) {
    return 'Enviadas: $submitted/$total';
  }

  @override
  String kelimeIslemYourScore(int points) {
    return 'Tu puntuación: $points';
  }

  @override
  String get kelimeIslemWordGoal => 'Forma la palabra más larga';

  @override
  String get kelimeIslemJoker => 'Comodín';

  @override
  String get kelimeIslemClear => 'Borrar';

  @override
  String get kelimeIslemCheckingAnswer => 'Comprobando…';

  @override
  String kelimeIslemBoardResult(int result, int difference) {
    return 'Tablero: $result (diferencia: $difference)';
  }

  @override
  String kelimeIslemSavedResult(int result, int difference) {
    return '📌 Guardado: $result (diferencia: $difference)';
  }

  @override
  String kelimeIslemConfirmBestResult(int result) {
    return 'Confirmar el mejor resultado ($result)';
  }

  @override
  String get kelimeIslemSaveAndReset => 'Guardar y reiniciar';

  @override
  String kelimeIslemAnswerSaved(int points) {
    return '¡Respuesta guardada! +$points pts. 🎉';
  }

  @override
  String kelimeIslemWaitingForPlayers(int submitted, int total) {
    return 'Esperando a los demás jugadores ($submitted/$total)…';
  }

  @override
  String kelimeIslemExactWinner(String player) {
    return '🎯 ¡$player alcanzó el objetivo exacto!';
  }

  @override
  String kelimeIslemRoundResultsNumbered(int round) {
    return '⏱ Resultados de la ronda $round';
  }

  @override
  String kelimeIslemExampleSolution(String solution) {
    return 'Ejemplo de solución: $solution';
  }

  @override
  String get kelimeIslemNoAnswer => 'No se envió ninguna respuesta';

  @override
  String kelimeIslemTotalScore(int points) {
    return 'Total: $points';
  }

  @override
  String get kelimeIslemNextRound => 'Siguiente ronda';

  @override
  String get kelimeIslemWaitingForNextRound =>
      'Esperando a que el anfitrión inicie la siguiente ronda…';

  @override
  String get kelimeIslemTitle => 'Letras y números';

  @override
  String get kelimeIslemInviteOnWhatsApp => 'Invitar por WhatsApp';

  @override
  String get kelimeIslemWaitingForHost =>
      'Esperando a que el anfitrión inicie la partida…';

  @override
  String get kelimeIslemLeaveRoom => 'Salir de la sala';

  @override
  String get kelimeIslemArenaSubtitle => 'ARENA DE LETRAS Y NÚMEROS';

  @override
  String kelimeIslemWelcome(String player) {
    return '¡Te damos la bienvenida, $player!';
  }

  @override
  String get kelimeIslemInstructions =>
      'Forma la palabra más larga con ocho letras y un comodín. Después alcanza el objetivo con seis números.';

  @override
  String get kelimeIslemMultiplayer => 'Multijugador';

  @override
  String get kelimeIslemDifficulty => 'Dificultad de las palabras';

  @override
  String get kelimeIslemPlaySolo => 'Jugar en solitario';

  @override
  String get kelimeIslemPlayWithFriends => 'Jugar con amigos (2–10 personas)';

  @override
  String get kelimeIslemRoomPackChanged =>
      'Cambió el paquete de palabras de la sala.';

  @override
  String get kelimeIslemInvalidIntegerOperation =>
      '¡Operación de enteros no válida!';

  @override
  String kelimeIslemPvpInvalidWord(int points, String word) {
    return '$word (no válida, $points puntos)';
  }

  @override
  String kelimeIslemPvpNoWord(int points) {
    return 'No se formó ninguna palabra válida ($points puntos)';
  }

  @override
  String kelimeIslemPvpWin(int points) {
    return '¡Has ganado! 🏆\n+$points puntos';
  }

  @override
  String kelimeIslemPvpLoss(int points) {
    return '¡Tu rival ha ganado! 😢\nTus puntos: $points';
  }

  @override
  String kelimeIslemPvpTie(int points) {
    return '¡Empate! 🤝\nPuntos: $points';
  }

  @override
  String get kelimeIslemMatchOver => '¡PARTIDA TERMINADA!';

  @override
  String get kelimeIslemBackToLobby => 'Volver a la sala';

  @override
  String kelimeIslemWaitingForPlayer(String player) {
    return 'Esperando a $player…';
  }

  @override
  String get kelimeIslemRoundResults => 'RESULTADOS DE LA RONDA';

  @override
  String get kelimeIslemFinishMatch => 'Terminar partida';

  @override
  String get kelimeIslemLeaderboardTitle => 'CLASIFICACIÓN';

  @override
  String get kelimeIslemOverall => 'Total';

  @override
  String get kelimeIslemPvp => 'PvP';

  @override
  String get kelimeIslemLeaderboardError => 'Error al cargar la clasificación.';

  @override
  String get kelimeIslemEmptyLeaderboard =>
      'Aún no hay puntuaciones.\n¡Juega la primera partida!';

  @override
  String get kelimeIslemSoloShort => 'Individual';

  @override
  String get appLanguageTooltip => 'Idioma de la aplicación';

  @override
  String get guestPlayer => 'Invitado';

  @override
  String welcomeNamedPlayer(String player) {
    return '¡Te damos la bienvenida, $player!';
  }

  @override
  String readyNamedPlayer(String player) {
    return '¿Todo listo, $player?';
  }

  @override
  String roomInviteSignIn(String code) {
    return 'Invitación recibida (código: $code). Inicia sesión para unirte.';
  }

  @override
  String get roomInviteDetected =>
      '¡Invitación detectada! Te llevamos a la sala…';

  @override
  String get roomInviteFailed => 'No se pudo abrir la invitación.';

  @override
  String get roomInviteShareFailed =>
      'No se pudo compartir la invitación. Puedes copiar el código de la sala.';

  @override
  String namedGameInviteTitle(String game) {
    return '🎮 Invitación a $game';
  }

  @override
  String namedGameInviteBody(String player, String game) {
    return '$player te invita a jugar a $game.';
  }

  @override
  String get profileNicknamePrompt => 'Introduce un apodo para empezar';

  @override
  String get nicknameLabel => 'Tu apodo';

  @override
  String get continueButton => 'Continuar';

  @override
  String get nicknameTaken => 'Este apodo ya está en uso. Prueba con otro.';

  @override
  String get nicknameDialogTitle => '¿Cómo quieres que te llamemos?';

  @override
  String get nicknameExample => 'P. ej. Jugador123';

  @override
  String get nicknameRequired => 'Introduce un apodo';

  @override
  String nicknameMinLength(int count) {
    return 'Tu apodo debe tener al menos $count caracteres.';
  }

  @override
  String get beginButton => 'EMPEZAR';

  @override
  String get tournamentFinished => '🏆 TORNEO TERMINADO 🏆';

  @override
  String get tournamentChampions => '¡Estos son los campeones!';

  @override
  String scoreWithPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points puntos',
      one: '1 punto',
    );
    return '$_temp0';
  }

  @override
  String get commonSelfInvite => 'No puedes enviarte una solicitud de amistad.';

  @override
  String get commonInviteFailed =>
      'No se pudo enviar la solicitud. Inténtalo de nuevo.';

  @override
  String get commonActionFailed =>
      'No se pudo completar la acción. Inténtalo de nuevo.';

  @override
  String get commonPlayWithFriends => 'Jugar con amigos (2–10 personas)';

  @override
  String get commonCreateRoom => 'Crear sala';

  @override
  String get commonJoinByCode => 'Unirse con código';

  @override
  String get commonFriendName => 'Nombre de usuario de tu amigo…';

  @override
  String get commonSendRequest => 'Enviar solicitud';

  @override
  String get commonSentFriendRequest => 'Ha enviado una solicitud de amistad';

  @override
  String get commonInviteFriends => 'Tus amigos (crear sala e invitar)';

  @override
  String get commonCreateRoomFailed =>
      'No se pudo crear la sala. Inténtalo de nuevo.';

  @override
  String get commonJoinRoom => 'Unirse a la sala';

  @override
  String get commonConnectionFailed =>
      'No se pudo conectar. Inténtalo de nuevo.';

  @override
  String get commonShareCodeInstructions =>
      'Tus amigos pueden unirse a la sala con el siguiente código.';

  @override
  String get commonInviteWhatsApp => 'Invitar por WhatsApp';

  @override
  String get commonSendInviteCode => 'Enviar el código como invitación';

  @override
  String get commonStartFailed =>
      'No se pudo iniciar la partida. Inténtalo de nuevo.';

  @override
  String get commonWaitingForPlayers => 'Esperando al menos a 2 jugadores…';

  @override
  String get commonWaitingForHost =>
      'Esperando a que el anfitrión inicie la partida…';

  @override
  String get commonLeaveFailed =>
      'No se pudo salir de la sala. Inténtalo de nuevo.';

  @override
  String get commonLeaveRoom => 'Salir de la sala';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonLeaderboard => 'Clasificación';

  @override
  String get commonLeaderboardFailed => 'No se pudo cargar la clasificación.';

  @override
  String get commonNoScores => 'Aún no hay puntuaciones.';

  @override
  String get commonTotal => 'Total';

  @override
  String get commonSolo => 'Individual';

  @override
  String get commonMultiplayer => 'Multijugador (arena)';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonSubmit => 'ENVIAR';

  @override
  String get commonDelete => 'Borrar';

  @override
  String get commonRoundOver => 'Ronda terminada';

  @override
  String get commonFinalResults => 'Ver resultados finales';

  @override
  String get commonNextRoundFailed =>
      'No se pudo iniciar la siguiente ronda. Inténtalo de nuevo.';

  @override
  String get commonConnectionTimedOut =>
      'Saliste de la sala porque se agotó el tiempo de conexión.';

  @override
  String get commonScoreSaveFailed =>
      'No se pudo guardar tu puntuación en la clasificación.';

  @override
  String get commonReadPackFailed =>
      'No se pudo leer el paquete de palabras. Inténtalo de nuevo.';

  @override
  String commonAlreadyFriend(String name) {
    return '¡$name ya está en tu lista de amigos!';
  }

  @override
  String commonPendingRequest(String name) {
    return 'Ya tienes una solicitud pendiente para $name.';
  }

  @override
  String commonRequestSent(String name) {
    return '¡Solicitud de amistad enviada a $name!';
  }

  @override
  String commonFriendAdded(String name) {
    return '¡$name ya está en tu lista de amigos!';
  }

  @override
  String commonIncomingRequests(int count) {
    return 'Solicitudes de amistad recibidas ($count)';
  }

  @override
  String commonStartGame(int count) {
    return 'Iniciar partida ($count jugadores)';
  }

  @override
  String commonRoomTitle(int count) {
    return 'Sala de juego ($count/10)';
  }

  @override
  String commonInvitation(String game, String code) {
    return '¡Únete a mi partida de $game! Código: $code';
  }

  @override
  String get gameSelectionTitle => 'Elige un juego';

  @override
  String get gameSelectionPrompt => '¿A qué juego quieres jugar?';

  @override
  String get categoriesCardDescription => 'Juego de palabras y categorías';

  @override
  String get playGameButton => 'JUGAR';

  @override
  String get hangmanTitle => 'Ahorcado';

  @override
  String get hangmanCardDescription => 'Adivina la palabra oculta';

  @override
  String get wordleTitle => 'Palabra Oculta (Wordle)';

  @override
  String get wordleCardDescription =>
      'Adivina la palabra de 5 letras en 6 intentos';

  @override
  String get harfAlTitle => 'Pide Letra';

  @override
  String get harfAlCardDescription => 'Pide letras y resuelve rápido';

  @override
  String get sonHarfTitle => 'Cadena de Palabras';

  @override
  String get sonHarfCardDescription => 'Forma cadenas antes de que explote';

  @override
  String get tabooTitle => 'Tabú';

  @override
  String get tabooCardDescription =>
      'Describe palabras sin usar las prohibidas';

  @override
  String get userAgreementText =>
      'He leído el Acuerdo de Usuario. Acepto que hay tolerancia cero para contenido objetable, abusivo u ofensivo.';

  @override
  String get userAgreementRequired =>
      'Debes aceptar el Acuerdo de Usuario para entrar al juego.';

  @override
  String get reportPlayerTitle => 'Reportar / Bloquear';

  @override
  String reportPlayerDescription(String player) {
    return '¿Deseas reportar y bloquear al usuario \'$player\' por contenido inapropiado?\n\nEsto será revisado en 24 horas y el usuario se ocultará al instante.';
  }

  @override
  String get reportPlayerBlock => 'Bloquear';

  @override
  String get reportPlayerSuccess => 'Usuario bloqueado. Ya no aparecerá.';

  @override
  String get reportPlayerTooltip => 'Reportar y Bloquear';

  @override
  String hangmanDefinitionHint(String clue) {
    return 'Pista: $clue';
  }
}
