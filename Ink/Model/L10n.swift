//
//  L10n.swift
//  Ink
//
//  v2 interface strings in en, tr, az, ru, es. Placeholders are {0}, {1}, ...
//  Pending Victoria's review (tone and translation) before release.
//

import Foundation
import InkEngine

@MainActor
enum L10n {
    static var language: Language = .english

    static var locale: Locale { language.locale }

    static func t(_ key: String, _ args: Any...) -> String {
        var text = table[key]?[language] ?? table[key]?[.english] ?? key
        for (index, arg) in args.enumerated() {
            text = text.replacingOccurrences(of: "{\(index)}", with: "\(arg)")
        }
        return text
    }

    static func livesLeft(_ left: Int, of lives: Int) -> String { t("game.lives", left, lives) }

    static func semesterName(_ number: Int) -> String { t("semester.name.\(number)") }

    static func semesterTitle(_ number: Int) -> String { t("semester.title", number, semesterName(number)) }

    /// Before the release epoch the Daily has no number yet, so it is shown as a preview.
    static func dailyTitle(_ number: Int) -> String {
        number >= 1 ? t("daily.number", number) : t("daily.preview")
    }

    static func modeSubtitle(_ mode: PlayMode) -> String {
        switch mode {
        case .semester(let number, let word): t("mode.sub.semester", number, word, Rules.wordsPerSemester)
        case .free(let level, _): t("mode.sub.free", t("level.\(level.rawValue)"))
        case .daily(let number): dailyTitle(number)
        case .duel: t("mode.duel")
        }
    }

    static let storeLink = "https://apps.apple.com/app/id6760973464"

    /// Spoiler-free share text: status, mistakes and the hit/miss squares, never the word.
    static func dailyShare(number: Int, won: Bool, mistakes: Int, pattern: [Bool]) -> String {
        let squares = pattern.map { $0 ? "🟩" : "🟥" }.joined()
        let status = t(won ? "daily.passed" : "daily.failed")
        return t("share.daily", dailyTitle(number), status, mistakes) + "\n" + squares + "\n" + storeLink
    }

    private typealias Row = [Language: String]

    private static func row(_ en: String, _ tr: String, _ az: String, _ ru: String, _ es: String) -> Row {
        [.english: en, .turkish: tr, .azerbaijani: az, .russian: ru, .spanish: es]
    }

    private static let table: [String: Row] = [
        // Tabs and common
        "tab.desk": row("Desk", "Masa", "Masa", "Парта", "Pupitre"),
        "tab.semesters": row("Semesters", "Dönemler", "Semestrlər", "Семестры", "Semestres"),
        "tab.stickers": row("Stickers", "Çıkartmalar", "Stikerlər", "Наклейки", "Pegatinas"),
        "tab.report": row("Report card", "Karne", "Qiymət vərəqi", "Табель", "Boletín"),
        "common.back": row("Back", "Geri", "Geri", "Назад", "Atrás"),
        "common.close": row("Close", "Kapat", "Bağla", "Закрыть", "Cerrar"),
        "common.cancel": row("Cancel", "Vazgeç", "Ləğv et", "Отмена", "Cancelar"),

        // Desk
        "desk.gpa": row("GPA {0}", "Ort. {0}", "ÜOB {0}", "Балл {0}", "Media {0}"),
        "desk.continue": row("Continue", "Devam et", "Davam et", "Продолжить", "Continuar"),
        "desk.playWord": row("Play word {0}", "{0}. kelimeyi oyna", "{0}-ci sözü oyna", "Слово {0}", "Jugar palabra {0}"),
        "desk.playFinal": row("Final exam", "Final sınavı", "Yekun imtahan", "Итоговый экзамен", "Examen final"),
        "desk.allPassed": row("Every semester passed. Free play awaits.", "Tüm dönemler geçildi. Serbest oyun seni bekliyor.", "Bütün semestrlər keçildi. Sərbəst oyun səni gözləyir.", "Все семестры сданы. Ждёт свободная игра.", "Todos los semestres aprobados. Te espera el juego libre."),
        "mode.free": row("Free play", "Serbest oyun", "Sərbəst oyun", "Свободная игра", "Juego libre"),
        "mode.free.sub": row("Topic and level", "Konu ve seviye", "Mövzu və səviyyə", "Тема и уровень", "Tema y nivel"),
        "mode.blitz": row("Blitz", "Blitz", "Blits", "Блиц", "Blitz"),
        "mode.duel": row("Duel", "Düello", "Duel", "Дуэль", "Duelo"),
        "mode.notebook": row("Word notebook", "Kelime defteri", "Söz dəftəri", "Словарик", "Cuaderno"),
        "mode.notebook.sub": row("{0} words solved", "{0} kelime çözüldü", "{0} söz tapılıb", "Отгадано слов: {0}", "{0} palabras resueltas"),
        "mode.sub.semester": row("Semester {0} · word {1}/{2}", "Dönem {0} · kelime {1}/{2}", "Semestr {0} · söz {1}/{2}", "Семестр {0} · слово {1}/{2}", "Semestre {0} · palabra {1}/{2}"),
        "mode.sub.free": row("Free play · {0}", "Serbest oyun · {0}", "Sərbəst oyun · {0}", "Свободная игра · {0}", "Juego libre · {0}"),

        // Levels
        "level.Easy": row("Easy", "Kolay", "Asan", "Легко", "Fácil"),
        "level.Medium": row("Medium", "Orta", "Orta", "Средне", "Medio"),
        "level.Hard": row("Hard", "Zor", "Çətin", "Сложно", "Difícil"),
        "level.Nightmare": row("Nightmare", "Kabus", "Kabus", "Кошмар", "Pesadilla"),

        // Semesters
        "semester.name.1": row("Kindergarten", "Anaokulu", "Uşaq bağçası", "Детский сад", "Preescolar"),
        "semester.name.2": row("Primary School", "İlkokul", "İbtidai sinif", "Начальная школа", "Primaria"),
        "semester.name.3": row("Science Year", "Fen Yılı", "Elm ili", "Год науки", "Año de ciencias"),
        "semester.name.4": row("High School", "Lise", "Orta məktəb", "Старшая школа", "Bachillerato"),
        "semester.name.5": row("University", "Üniversite", "Universitet", "Университет", "Universidad"),
        "semester.name.6": row("PhD", "Doktora", "Doktorantura", "Аспирантура", "Doctorado"),
        "semester.title": row("Semester {0}: {1}", "Dönem {0}: {1}", "Semestr {0}: {1}", "Семестр {0}: {1}", "Semestre {0}: {1}"),
        "semester.currentSub": row("10 words · {0} lives each", "10 kelime · her biri {0} can", "10 söz · hər birində {0} can", "10 слов · по {0} жизней", "10 palabras · {0} vidas cada una"),
        "semester.finalNote": row("Final exam: {0} lives, no power-ups.", "Final sınavı: {0} can, güçlendirme yok.", "Yekun imtahan: {0} can, köməkçi yoxdur.", "Итоговый экзамен: {0} жизни, без подсказок.", "Examen final: {0} vidas, sin ayudas."),
        "semester.final": row("FINAL", "FİNAL", "YEKUN", "ФИНАЛ", "FINAL"),
        "semester.passedSub": row("Passed · GPA {0}", "Geçti · Ort. {0}", "Keçdi · ÜOB {0}", "Сдано · балл {0}", "Aprobado · media {0}"),
        "semester.lockedSub": row("Pass {0} with GPA 2.0+", "{0} dönemini 2.0+ ortalamayla geç", "{0} semestrini 2.0+ ÜOB ilə keç", "Сдай «{0}» со средним 2.0+", "Aprueba {0} con media 2.0+"),

        // Daily
        "daily.title": row("Daily Exam", "Günlük Sınav", "Gündəlik imtahan", "Ежедневный экзамен", "Examen diario"),
        "daily.number": row("Daily Exam #{0}", "Günlük Sınav #{0}", "Gündəlik imtahan #{0}", "Экзамен дня №{0}", "Examen diario #{0}"),
        "daily.preview": row("Daily Exam", "Günlük Sınav", "Gündəlik imtahan", "Экзамен дня", "Examen diario"),
        "daily.sub": row("Same word for everyone today.", "Bugün herkese aynı kelime.", "Bu gün hamı üçün eyni söz.", "Сегодня одно слово для всех.", "Hoy, la misma palabra para todos."),
        "daily.doneShort": row("Done today. Back tomorrow.", "Bugünlük bitti. Yarın gel.", "Bu günlük bitdi. Sabah gəl.", "На сегодня всё. Ждём завтра.", "Hecho por hoy. Vuelve mañana."),
        "daily.rules": row("One word. Everyone. 6 lives, no power-ups.", "Tek kelime. Herkes. 6 can, güçlendirme yok.", "Bir söz. Hamı. 6 can, köməkçi yoxdur.", "Одно слово. Для всех. 6 жизней, без подсказок.", "Una palabra. Para todos. 6 vidas, sin ayudas."),
        "daily.start": row("Start today's exam", "Bugünkü sınava başla", "Bugünkü imtahana başla", "Начать экзамен дня", "Empezar el examen de hoy"),
        "daily.passed": row("PASSED", "GEÇTİ", "KEÇDİ", "СДАНО", "APROBADO"),
        "daily.failed": row("FAILED", "KALDI", "QALDI", "ПРОВАЛ", "SUSPENSO"),
        "daily.stats": row("Mistakes: {0} · {1} s", "{0} hata · {1} sn", "{0} səhv · {1} san", "ошибок: {0} · {1} с", "Errores: {0} · {1} s"),
        "daily.share": row("Share without spoilers", "Spoiler vermeden paylaş", "Sözü açmadan paylaş", "Поделиться без спойлеров", "Compartir sin spoilers"),
        "daily.thisWeek": row("This week", "Bu hafta", "Bu həftə", "Эта неделя", "Esta semana"),
        "daily.streak": row("{0}-day streak", "{0} günlük seri", "{0} günlük seriya", "Серия: {0} дн.", "Racha de {0} días"),
        "daily.streakShort": row("{0} days", "{0} gün", "{0} gün", "{0} дн.", "{0} días"),
        "daily.hallPass": row("Missed a day? One free hall pass per week keeps the streak alive.", "Bir gün mü kaçırdın? Haftada bir izin seriyi korur.", "Bir gün buraxdın? Həftədə bir icazə seriyanı qoruyur.", "Пропустил день? Одна справка в неделю сохраняет серию.", "¿Faltaste un día? Un justificante por semana salva la racha."),
        "daily.next": row("Next exam: {0}", "Sonraki sınav: {0}", "Növbəti imtahan: {0}", "Следующий экзамен: {0}", "Próximo examen: {0}"),
        "share.daily": row("Ink & Irony · {0} · {1} · Mistakes: {2}", "Ink & Irony · {0} · {1} · {2} hata", "Ink & Irony · {0} · {1} · {2} səhv", "Ink & Irony · {0} · {1} · ошибок: {2}", "Ink & Irony · {0} · {1} · Errores: {2}"),

        // Game
        "game.lives": row("{0} of {1} lives left", "{1} candan {0} kaldı", "{1} candan {0} qalıb", "Осталось {0} из {1}", "Quedan {0} de {1} vidas"),
        "game.score": row("Score", "Puan", "Xal", "Очки", "Puntos"),
        "game.combo": row("combo ×{0}", "kombo ×{0}", "kombo ×{0}", "комбо ×{0}", "combo ×{0}"),
        "game.hint": row("Hint: {0}", "İpucu: {0}", "İpucu: {0}", "Подсказка: {0}", "Pista: {0}"),
        "game.leave": row("Leave the exam", "Sınavdan çık", "İmtahandan çıx", "Покинуть экзамен", "Salir del examen"),
        "game.noPowerUps": row("No power-ups in this exam.", "Bu sınavda güçlendirme yok.", "Bu imtahanda köməkçi yoxdur.", "В этом экзамене без подсказок.", "Sin ayudas en este examen."),
        "power.eraser": row("Eraser", "Silgi", "Pozan", "Ластик", "Goma"),
        "power.reveal": row("Reveal", "Göster", "Göstər", "Открыть", "Revelar"),
        "power.hint": row("Hint", "İpucu", "İpucu", "Подсказка", "Pista"),
        "power.cost": row("{0} ink", "{0} mürekkep", "{0} mürəkkəb", "{0} чернил", "{0} tinta"),
        "power.needInk": row("{0} ink needed", "{0} mürekkep gerekli", "{0} mürəkkəb lazımdır", "Нужно {0} чернил", "Necesitas {0} de tinta"),
        "power.notAllowed": row("No power-ups here.", "Burada güçlendirme yok.", "Burada köməkçi yoxdur.", "Здесь без подсказок.", "Aquí no hay ayudas."),
        "over.escaped": row("ESCAPED!", "KAÇTI!", "QAÇDI!", "СБЕЖАЛ!", "¡ESCAPÓ!"),
        "over.detention": row("DETENTION.", "CEZA.", "CƏZA.", "НАКАЗАН.", "CASTIGADO."),
        "over.wonNote": row("Score {0} · Mistakes: {1}", "Puan {0} · {1} hata", "Xal {0} · {1} səhv", "Очки {0} · ошибок: {1}", "Puntos {0} · Errores: {1}"),
        "over.lostNote": row("The word was {0}.", "Kelime: {0}.", "Söz: {0}.", "Слово: {0}.", "La palabra era {0}."),
        "over.seeExam": row("See graded exam", "Notlu kâğıdı gör", "Qiymətli vərəqə bax", "Посмотреть оценку", "Ver el examen corregido"),

        // Result
        "result.exam": row("Exam · {0}", "Sınav · {0}", "İmtahan · {0}", "Экзамен · {0}", "Examen · {0}"),
        "result.name": row("Name: {0}", "Ad: {0}", "Ad: {0}", "Имя: {0}", "Nombre: {0}"),
        "result.student": row("Student", "Öğrenci", "Şagird", "Ученик", "Alumno"),
        "result.letters": row("Letters ({0})", "Harfler ({0})", "Hərflər ({0})", "Буквы ({0})", "Letras ({0})"),
        "result.bestCombo": row("Best combo ×{0}", "En iyi kombo ×{0}", "Ən yaxşı kombo ×{0}", "Лучшее комбо ×{0}", "Mejor combo ×{0}"),
        "result.lives": row("Lives left {0} × {1}", "Kalan can {0} × {1}", "Qalan can {0} × {1}", "Жизни {0} × {1}", "Vidas restantes {0} × {1}"),
        "result.powerUps": row("Power-ups ({0})", "Güçlendirmeler ({0})", "Köməkçilər ({0})", "Подсказки ({0})", "Ayudas ({0})"),
        "result.total": row("Total", "Toplam", "Cəmi", "Итого", "Total"),
        "result.next": row("Next word", "Sonraki kelime", "Növbəti söz", "Следующее слово", "Siguiente palabra"),
        "result.backToDesk": row("Back to the desk", "Masaya dön", "Masaya qayıt", "Вернуться за парту", "Volver al pupitre"),
        "result.share": row("Share result", "Sonucu paylaş", "Nəticəni paylaş", "Поделиться", "Compartir resultado"),
        "result.shareText": row("I got {0} on {1} in Ink & Irony ({2} points). Your turn.", "Ink & Irony'de {1} için {0} aldım ({2} puan). Sıra sende.", "Ink & Irony-də {1} sözü üçün {0} aldım ({2} xal). Növbə səndədir.", "Получил {0} за слово {1} в Ink & Irony ({2} очков). Твоя очередь.", "Saqué {0} con {1} en Ink & Irony ({2} puntos). Te toca."),
        "result.semesterPassed": row("Semester passed! {0} is open.", "Dönem geçildi! {0} açıldı.", "Semestr keçildi! {0} açıldı.", "Семестр сдан! Открыт: {0}.", "¡Semestre aprobado! {0} desbloqueado."),
        "result.allPassed": row("PhD complete. Even I am impressed.", "Doktora tamam. Ben bile etkilendim.", "Doktorantura bitdi. Hətta mən də təsirləndim.", "Аспирантура окончена. Даже я впечатлена.", "Doctorado completo. Hasta yo estoy impresionada."),
        "result.semesterFailed": row("GPA below 2.0. The semester starts again with new words.", "Ortalama 2.0'ın altında. Dönem yeni kelimelerle baştan.", "ÜOB 2.0-dan aşağıdır. Semestr yeni sözlərlə yenidən başlayır.", "Средний балл ниже 2.0. Семестр начнётся заново с новыми словами.", "Media por debajo de 2.0. El semestre empieza de nuevo con otras palabras."),

        // Report card and stickers
        "report.solved": row("Words solved", "Çözülen kelime", "Tapılan söz", "Отгадано", "Resueltas"),
        "report.rate": row("Pass rate", "Başarı", "Uğur", "Успех", "Aciertos"),
        "report.best": row("Best score", "En iyi puan", "Ən yaxşı xal", "Рекорд", "Mejor puntuación"),
        "report.streak": row("Daily streak", "Günlük seri", "Gündəlik seriya", "Серия дней", "Racha diaria"),
        "report.ink": row("Ink drops", "Mürekkep", "Mürəkkəb", "Чернила", "Tinta"),
        "report.played": row("Exams", "Sınavlar", "İmtahanlar", "Экзамены", "Exámenes"),
        "report.byLanguage": row("By language", "Dillere göre", "Dillər üzrə", "По языкам", "Por idioma"),
        "report.langLine": row("{0} solved · {1}", "{0} çözüldü · {1}", "{0} tapılıb · {1}", "{0} отгадано · {1}", "{0} resueltas · {1}"),
        "report.recent": row("Recent exams", "Son sınavlar", "Son imtahanlar", "Последние экзамены", "Exámenes recientes"),
        "report.empty": row("No exams yet. Ms. Irony is waiting.", "Henüz sınav yok. Bayan İroni bekliyor.", "Hələ imtahan yoxdur. Xanım İroni gözləyir.", "Экзаменов пока нет. Мисс Ирония ждёт.", "Aún no hay exámenes. La señorita Ironía espera."),
        "stickers.count": row("{0} of {1}", "{0} / {1}", "{0} / {1}", "{0} из {1}", "{0} de {1}"),
        "stickers.earned": row("Earned", "Kazanıldı", "Qazanılıb", "Получена", "Conseguida"),
        "stickers.locked": row("Locked", "Kilitli", "Bağlı", "Закрыта", "Bloqueada"),

        // Settings
        "settings.title": row("Settings", "Ayarlar", "Parametrlər", "Настройки", "Ajustes"),
        "settings.language": row("Language", "Dil", "Dil", "Язык", "Idioma"),
        "settings.languageNote": row("Words, keyboard and the teacher follow this language.", "Kelimeler, klavye ve öğretmen bu dili kullanır.", "Sözlər, klaviatura və müəllim bu dildədir.", "Слова, клавиатура и учитель — на этом языке.", "Las palabras, el teclado y la profesora usan este idioma."),
        "settings.teacher": row("Teacher", "Öğretmen", "Müəllim", "Учитель", "Profesora"),
        "settings.strict": row("Strict", "Sert", "Sərt", "Строгая", "Estricta"),
        "settings.gentle": row("Gentle", "Nazik", "Mülayim", "Мягкая", "Amable"),
        "settings.theme": row("Theme", "Tema", "Mövzu", "Тема", "Tema"),
        "settings.themeSystem": row("System", "Sistem", "Sistem", "Система", "Sistema"),
        "settings.themePaper": row("Paper", "Kâğıt", "Kağız", "Бумага", "Papel"),
        "settings.themeChalk": row("Chalkboard", "Kara tahta", "Lövhə", "Доска", "Pizarra"),
        "settings.feel": row("Sound and haptics", "Ses ve titreşim", "Səs və vibrasiya", "Звук и вибрация", "Sonido y vibración"),
        "settings.sound": row("Sound effects", "Ses efektleri", "Səs effektləri", "Звуковые эффекты", "Efectos de sonido"),
        "settings.haptics": row("Haptics", "Titreşim", "Vibrasiya", "Вибрация", "Vibración"),
        "settings.name": row("Your name on the exam", "Sınavdaki adın", "İmtahandakı adın", "Имя на экзамене", "Tu nombre en el examen"),
        "settings.reset": row("Reset all progress", "Tüm ilerlemeyi sıfırla", "Bütün irəliləyişi sıfırla", "Сбросить весь прогресс", "Borrar todo el progreso"),
        "settings.resetTitle": row("Reset everything?", "Her şey sıfırlansın mı?", "Hər şey sıfırlansın?", "Сбросить всё?", "¿Borrarlo todo?"),
        "settings.resetMessage": row("Exams, grades, ink and stickers will be erased. This cannot be undone.", "Sınavlar, notlar, mürekkep ve çıkartmalar silinecek. Geri alınamaz.", "İmtahanlar, qiymətlər, mürəkkəb və stikerlər silinəcək. Geri qaytarmaq olmaz.", "Экзамены, оценки, чернила и наклейки будут удалены. Это нельзя отменить.", "Se borrarán exámenes, notas, tinta y pegatinas. No se puede deshacer."),
        "settings.resetConfirm": row("Reset", "Sıfırla", "Sıfırla", "Сбросить", "Borrar"),

        // Free play and onboarding
        "free.topic": row("Topic", "Konu", "Mövzu", "Тема", "Tema"),
        "free.level": row("Level", "Seviye", "Səviyyə", "Уровень", "Nivel"),
        "free.lives": row("{0} lives", "{0} can", "{0} can", "жизней: {0}", "{0} vidas"),
        "free.start": row("Start", "Başla", "Başla", "Начать", "Empezar"),
        "onboarding.intro": row("I am Ms. Irony. I grade in red pen. Pick your language and try not to disappoint me.", "Ben Bayan İroni. Kırmızı kalemle not veririm. Dilini seç ve beni hayal kırıklığına uğratma.", "Mən Xanım İroniyəm. Qırmızı qələmlə qiymət yazıram. Dilini seç və məni məyus etməməyə çalış.", "Я мисс Ирония. Ставлю оценки красной ручкой. Выбери язык и постарайся меня не разочаровать.", "Soy la señorita Ironía. Califico con bolígrafo rojo. Elige tu idioma e intenta no decepcionarme."),
        "splash.tagline": row("Class is in session.", "Ders başladı.", "Dərs başladı.", "Урок начался.", "Empieza la clase."),
        "intro.skip": row("Skip", "Geç", "Keç", "Пропустить", "Saltar"),
        "intro.next": row("Next page", "Sonraki sayfa", "Növbəti səhifə", "Дальше", "Siguiente"),
        "intro.toForm": row("To the enrollment form", "Kayıt formuna", "Qeydiyyat formasına", "К анкете", "A la matrícula"),
        "intro.page": row("Page {0} of {1}", "Sayfa {0} / {1}", "Səhifə {0} / {1}", "Страница {0} из {1}", "Página {0} de {1}"),
        "intro.1.title": row("Meet Ms. Irony", "Bayan İroni ile tanış ol", "Xanım İroni ilə tanış ol", "Знакомься: мисс Ирония", "Conoce a la señorita Ironía"),
        "intro.1.text": row("Your teacher grades every letter in red pen. She is dry, sarcastic and secretly on your side. Prefer kindness? Pick the gentle manner on the enrollment form.", "Öğretmenin her harfi kırmızı kalemle notlar. Kuru, alaycı ve gizlice senin tarafında. Nezaket mi istersin? Kayıt formunda nazik tavrı seç.", "Müəllimin hər hərfi qırmızı qələmlə qiymətləndirir. Quru, sarkastik və gizlicə sənin tərəfindədir. Mülayimlik istəyirsən? Qeydiyyat formasında mülayim rəftarı seç.", "Учитель оценивает каждую букву красной ручкой. Сухая, саркастичная и втайне на твоей стороне. Хочешь мягче? Выбери мягкий характер в анкете.", "Tu profesora corrige cada letra con bolígrafo rojo. Seca, sarcástica y en secreto de tu lado. ¿Prefieres amabilidad? Elige el carácter amable en la matrícula."),
        "intro.1.quote": row("I have read your file. It is short. Let us lengthen it.", "Dosyanı okudum. Kısa. Biraz uzatalım.", "Faylını oxudum. Qısadır. Gəl onu uzadaq.", "Я прочитала твоё дело. Оно короткое. Давай допишем.", "He leído tu expediente. Es corto. Alarguémoslo."),
        "intro.2.title": row("Guess the word", "Kelimeyi tahmin et", "Sözü tap", "Угадай слово", "Adivina la palabra"),
        "intro.2.text": row("Tap letters. Every faint pencil line is a life you still have; each wrong letter, she inks one in red. Finish the word before the gallows is complete and the Doodle jumps off the books and runs.", "Harflere dokun. Her soluk kalem çizgisi kalan bir candır; her yanlış harfte biri kırmızıyla çizilir. Darağacı tamamlanmadan kelimeyi bitir, Doodle kitaplardan atlayıp kaçsın.", "Hərflərə toxun. Hər solğun karandaş xətti qalan bir candır; hər səhv hərfdə biri qırmızı ilə çəkilir. Dar ağacı tamamlanmadan sözü tap, Doodle kitablardan tullanıb qaçsın.", "Нажимай на буквы. Каждая бледная линия карандаша — оставшаяся жизнь; за каждую ошибку учитель обводит одну красным. Отгадай слово до конца рисунка, и Дудл спрыгнет с книг и убежит.", "Toca letras. Cada línea tenue de lápiz es una vida que te queda; con cada error, ella repasa una en rojo. Termina la palabra antes de que se complete la horca y el Doodle saltará de los libros."),
        "intro.3.title": row("Earn your grades", "Notlarını kazan", "Qiymətlərini qazan", "Заработай оценки", "Gánate las notas"),
        "intro.3.text": row("Correct letters in a row build a combo. Ink drops buy an eraser, a reveal or a hint. Every word gets a grade from A+ to F; ten words make a semester, from Kindergarten to PhD. And one Daily Exam, the same for everyone, every day.", "Art arda doğru harfler kombo yapar. Mürekkep damlalarıyla silgi, göster veya ipucu alırsın. Her kelime A+ ile F arası not alır; on kelime bir dönemdir, anaokulundan doktoraya. Ve her gün herkese aynı Günlük Sınav.", "Ardıcıl düzgün hərflər kombo yaradır. Mürəkkəb damcıları ilə pozan, göstər və ya ipucu alırsan. Hər söz A+ ilə F arası qiymət alır; on söz bir semestrdir, uşaq bağçasından doktoranturaya. Və hər gün hamı üçün eyni Gündəlik imtahan.", "Верные буквы подряд дают комбо. За чернила можно взять ластик, открыть букву или подсказку. Каждое слово получает оценку от A+ до F; десять слов — семестр, от детского сада до аспирантуры. И каждый день один экзамен для всех.", "Las letras correctas seguidas suman combo. Con tinta compras goma, revelar o pista. Cada palabra recibe una nota de A+ a F; diez palabras son un semestre, de preescolar al doctorado. Y cada día, un Examen diario igual para todos."),
        "onboarding.firstDay": row("First day", "İlk gün", "İlk gün", "Первый день", "Primer día"),
        "onboarding.form": row("Enrollment form", "Kayıt formu", "Qeydiyyat forması", "Анкета ученика", "Hoja de matrícula"),
        "onboarding.nameLabel": row("Student name", "Öğrenci adı", "Şagirdin adı", "Имя ученика", "Nombre del alumno"),
        "onboarding.namePlaceholder": row("Your name", "Adın", "Adın", "Твоё имя", "Tu nombre"),
        "onboarding.langLabel": row("Language of instruction", "Eğitim dili", "Tədris dili", "Язык обучения", "Idioma de las clases"),
        "onboarding.toneLabel": row("Teacher's manner", "Öğretmenin tavrı", "Müəllimin rəftarı", "Характер учителя", "Carácter de la profesora"),
        "onboarding.strictSub": row("Dry sarcasm. Roasts your guesses.", "Kuru alay. Tahminlerine laf sokar.", "Quru sarkazm. Təxminlərinə söz atır.", "Сухой сарказм. Высмеивает догадки.", "Sarcasmo seco. Se burla de tus intentos."),
        "onboarding.gentleSub": row("Warm, kind, still witty.", "Sıcak, nazik, yine esprili.", "Mehriban, yumşaq, yenə hazırcavab.", "Тёплая, добрая, но с юмором.", "Cálida, amable y con gracia."),
        "onboarding.signature": row("Signature", "İmza", "İmza", "Подпись", "Firma"),
        "onboarding.date": row("Date", "Tarih", "Tarix", "Дата", "Fecha"),
        "onboarding.sign": row("Sign and enroll", "İmzala ve kaydol", "İmzala və qeydiyyatdan keç", "Подписать и поступить", "Firmar y matricularse"),
        "onboarding.enrolled": row("ENROLLED", "KAYITLI", "QƏBUL OLUNDU", "ЗАЧИСЛЕН", "MATRICULADO"),
        "onboarding.bubble.strict": row("Fill in the form. Neatly. I will know.", "Formu doldur. Düzgünce. Anlarım.", "Formanı doldur. Səliqəli. Mən bilərəm.", "Заполни анкету. Аккуратно. Я узнаю.", "Rellena la hoja. Con buena letra. Lo sabré."),
        "onboarding.bubble.gentle": row("Welcome! Fill in the form and we will begin together.", "Hoş geldin! Formu doldur, birlikte başlayalım.", "Xoş gəldin! Formanı doldur, birlikdə başlayaq.", "Добро пожаловать! Заполни анкету, и начнём вместе.", "¡Bienvenido! Rellena la hoja y empezamos juntos."),
        "onboarding.signed.strict": row("Enrolled, {0}. Do not make me regret it.", "Kaydın yapıldı, {0}. Pişman etme beni.", "Qəbul olundun, {0}. Məni peşman etmə.", "Зачислен, {0}. Не заставь пожалеть.", "Matriculado, {0}. No me hagas arrepentirme."),
        "onboarding.signed.noName": row("Enrolled. Nameless. Bold.", "Kaydın yapıldı. İsimsiz. Cesur.", "Qəbul olundun. Adsız. Cəsarətli.", "Зачислен. Без имени. Смело.", "Matriculado. Sin nombre. Valiente."),
        "onboarding.signed.gentle": row("Lovely handwriting. Off we go!", "Ne güzel el yazısı. Haydi başlayalım!", "Gözəl xətt. Gəl başlayaq!", "Прекрасный почерк. Вперёд!", "Qué letra tan bonita. ¡Vamos allá!"),
        "onboarding.start": row("Start Kindergarten", "Anaokuluna başla", "Uşaq bağçasından başla", "Начать с детского сада", "Empezar en preescolar"),

        // Resume, Blitz, Duel, notebook
        "game.resumed": row("Back again. The mistakes stayed.", "Geri geldin. Hatalar da burada.", "Qayıtdın. Səhvlər də yerindədir.", "Вернулся. Ошибки тоже на месте.", "Has vuelto. Los errores también siguen aquí."),
        "mode.blitz.sub": row("90 seconds", "90 saniye", "90 saniyə", "90 секунд", "90 segundos"),
        "mode.duel.sub": row("Two players, one phone", "İki oyuncu, tek telefon", "İki oyunçu, bir telefon", "Два игрока, один телефон", "Dos jugadores, un móvil"),
        "blitz.start": row("Ninety seconds. The clue is free.", "Doksan saniye. İpucu bedava.", "Doxsan saniyə. İpucu pulsuzdur.", "Девяносто секунд. Подсказка бесплатно.", "Noventa segundos. La pista es gratis."),
        "blitz.time": row("{0} seconds left", "{0} saniye kaldı", "{0} saniyə qalıb", "Осталось секунд: {0}", "Quedan {0} segundos"),
        "blitz.solved": row("Solved: {0}", "Çözülen: {0}", "Tapılıb: {0}", "Отгадано: {0}", "Resueltas: {0}"),
        "blitz.resultLabel": row("solved in one Blitz", "kelime, tek Blitz'de", "söz, bir Blitsdə", "отгадано за один блиц", "resueltas en un Blitz"),
        "blitz.newBest": row("New best: {0}", "Yeni rekor: {0}", "Yeni rekord: {0}", "Новый рекорд: {0}", "Nuevo récord: {0}"),
        "blitz.best": row("Your best: {0}", "Rekorun: {0}", "Rekordun: {0}", "Твой рекорд: {0}", "Tu récord: {0}"),
        "blitz.again": row("Play again", "Tekrar oyna", "Yenidən oyna", "Ещё раз", "Otra vez"),
        "blitz.share": row("My Ink & Irony Blitz score: {0}. Your turn.", "Ink & Irony Blitz'de {0} kelime çözdüm. Sıra sende.", "Ink & Irony Blitsdə {0} söz tapdım. Növbə səndədir.", "Мой результат в блице Ink & Irony: {0}. Твоя очередь.", "Mi marca en el Blitz de Ink & Irony: {0}. Te toca."),
        "duel.player": row("Player {0}", "{0}. oyuncu", "{0}-ci oyunçu", "Игрок {0}", "Jugador {0}"),
        "duel.write": row("Player {0}, write a word", "{0}. oyuncu, bir kelime yaz", "{0}-ci oyunçu, bir söz yaz", "Игрок {0}, загадай слово", "Jugador {0}, escribe una palabra"),
        "duel.teacher": row("Player {0}, look away. I will know.", "{0}. oyuncu, bakma. Anlarım.", "{0}-ci oyunçu, baxma. Mən bilərəm.", "Игрок {0}, не подглядывай. Я узнаю.", "Jugador {0}, no mires. Lo sabré."),
        "duel.placeholder": row("Your word", "Kelimen", "Sözün", "Твоё слово", "Tu palabra"),
        "duel.rule": row("One word, {0} to {1} letters.", "Tek kelime, {0} ile {1} harf arası.", "Bir söz, {0}-{1} hərf.", "Одно слово, от {0} до {1} букв.", "Una palabra, de {0} a {1} letras."),
        "duel.ready": row("Hide the word", "Kelimeyi sakla", "Sözü gizlət", "Спрятать слово", "Esconder la palabra"),
        "duel.pass": row("Hand the phone to player {0}", "Telefonu {0}. oyuncuya ver", "Telefonu {0}-ci oyunçuya ver", "Передай телефон игроку {0}", "Pasa el móvil al jugador {0}"),
        "duel.guess": row("Start guessing", "Tahmine başla", "Tapmağa başla", "Начать", "Empezar a adivinar"),
        "duel.swap": row("Swap places", "Yer değiştirin", "Yerinizi dəyişin", "Поменяться местами", "Cambiar de sitio"),
        "duel.verdict": row("See the verdict", "Sonucu gör", "Nəticəyə bax", "Узнать итог", "Ver el resultado"),
        "duel.wins": row("Player {0} wins", "{0}. oyuncu kazandı", "{0}-ci oyunçu qalib", "Победа: игрок {0}", "Gana el jugador {0}"),
        "duel.draw": row("A draw", "Berabere", "Heç-heçə", "Ничья", "Empate"),
        "duel.solvedLine": row("Solved · Mistakes: {0}", "Çözdü · {0} hata", "Tapdı · {0} səhv", "Отгадано · ошибок: {0}", "Resuelta · Errores: {0}"),
        "duel.lostLine": row("Not solved", "Çözemedi", "Tapmadı", "Не отгадано", "Sin resolver"),
        "duel.rematch": row("Rematch", "Rövanş", "Revanş", "Реванш", "Revancha"),
        "notebook.count": row("{0} of {1} words", "{1} kelimeden {0}", "{1} sözdən {0}", "{0} из {1} слов", "{0} de {1} palabras"),
        "notebook.empty": row("An empty page. Solve a word and I will write it down.", "Boş bir sayfa. Bir kelime çöz, yazayım.", "Boş səhifə. Bir söz tap, yazım.", "Пустая страница. Отгадай слово, и я его запишу.", "Una página vacía. Resuelve una palabra y la apunto."),

        // The full notebook
        "offer.title": row("The full notebook", "Tam defter", "Tam dəftər", "Полная тетрадь", "El cuaderno completo"),
        "offer.teacher": row("The rest of the course. Paid once, graded forever.", "Dersin geri kalanı. Bir kez ödenir, hep notlanır.", "Dərsin qalan hissəsi. Bir dəfə ödənilir, həmişə qiymətləndirilir.", "Остальная часть курса. Платишь раз, оценки навсегда.", "El resto del curso. Se paga una vez, se corrige siempre."),
        "offer.thanks": row("All of it is yours. I have noted it. In ink.", "Hepsi senin. Not aldım. Mürekkeple.", "Hamısı sənindir. Qeyd etdim. Mürəkkəblə.", "Всё твоё. Я записала. Чернилами.", "Todo es tuyo. Lo he apuntado. Con tinta."),
        "offer.semesters": row("Semesters 3 to 6, from Science Year to PhD", "3-6. dönemler, Fen Yılı'ndan Doktora'ya", "3-6-cı semestrlər, Elm ilindən doktoranturaya qədər", "Семестры 3-6, от Года науки до аспирантуры", "Semestres 3 a 6, del Año de ciencias al Doctorado"),
        "offer.blitz": row("Blitz: as many words as fit in 90 seconds", "Blitz: 90 saniyeye sığan kadar kelime", "Blits: 90 saniyəyə nə qədər söz sığsa", "Блиц: сколько слов успеешь за 90 секунд", "Blitz: todas las palabras que quepan en 90 segundos"),
        "offer.duel": row("Duel: write a word for a friend on the same phone", "Düello: aynı telefonda arkadaşına kelime yaz", "Duel: eyni telefonda dostuna söz yaz", "Дуэль: загадай слово другу на том же телефоне", "Duelo: escribe una palabra para un amigo en el mismo móvil"),
        "offer.levels": row("Hard and Nightmare in free play", "Serbest oyunda Zor ve Kabus", "Sərbəst oyunda Çətin və Kabus", "Уровни «Сложно» и «Кошмар» в свободной игре", "Difícil y Pesadilla en el juego libre"),
        "offer.free": row("The Daily Exam, the first two semesters, free play on Easy and Medium and the word notebook stay free.", "Günlük Sınav, ilk iki dönem, Kolay ve Orta serbest oyun ve kelime defteri ücretsiz kalır.", "Gündəlik imtahan, ilk iki semestr, Asan və Orta sərbəst oyun və söz dəftəri pulsuz qalır.", "Экзамен дня, первые два семестра, свободная игра на «Легко» и «Средне» и словарик остаются бесплатными.", "El Examen diario, los dos primeros semestres, el juego libre en Fácil y Medio y el cuaderno siguen siendo gratis."),
        "offer.buy": row("Buy for {0}", "{0} karşılığında al", "Al: {0}", "Купить за {0}", "Comprar por {0}"),
        "offer.once": row("One payment. No subscription, no ads.", "Tek ödeme. Abonelik yok, reklam yok.", "Bir ödəniş. Abunə yoxdur, reklam yoxdur.", "Один платёж. Без подписки и рекламы.", "Un solo pago. Sin suscripción ni anuncios."),
        "offer.restore": row("Restore purchase", "Satın alımı geri yükle", "Alışı bərpa et", "Восстановить покупку", "Restaurar compra"),
        "offer.done": row("Back to class", "Derse dön", "Dərsə qayıt", "Вернуться в класс", "Volver a clase"),
        "offer.retry": row("Try again", "Tekrar dene", "Yenidən cəhd et", "Повторить", "Reintentar"),
        "offer.pending": row("Waiting for approval. The notebook opens when Apple confirms it.", "Onay bekleniyor. Apple onaylayınca defter açılır.", "Təsdiq gözlənilir. Apple təsdiqləyəndə dəftər açılacaq.", "Ждём подтверждения. Тетрадь откроется, когда Apple подтвердит покупку.", "Esperando aprobación. El cuaderno se abrirá cuando Apple lo confirme."),
        "offer.unavailable": row("The App Store did not answer. Check the connection.", "App Store yanıt vermedi. Bağlantını kontrol et.", "App Store cavab vermədi. Bağlantını yoxla.", "App Store не отвечает. Проверь соединение.", "La App Store no responde. Revisa la conexión."),
        "offer.failed": row("The purchase did not go through. You were not charged.", "Satın alma tamamlanmadı. Ücret alınmadı.", "Alış baş tutmadı. Pul çıxılmadı.", "Покупка не прошла. Деньги не списаны.", "La compra no se completó. No se te ha cobrado."),
        "offer.nothing": row("No purchase found on this Apple Account.", "Bu Apple Hesabında satın alma bulunamadı.", "Bu Apple hesabında alış tapılmadı.", "На этом аккаунте Apple покупок нет.", "No hay compras en esta cuenta de Apple."),
        "semester.fullSub": row("Part of the full notebook", "Tam defterde", "Tam dəftərdə", "В полной тетради", "En el cuaderno completo"),
        "settings.full": row("Full notebook", "Tam defter", "Tam dəftər", "Полная тетрадь", "Cuaderno completo"),
        "settings.full.early": row("Everything is open and stays open. You enrolled early.", "Her şey açık ve açık kalacak. Erken kaydoldun.", "Hər şey açıqdır və açıq qalacaq. Erkən qeydiyyatdan keçmisən.", "Всё открыто и останется открытым. Ты записался рано.", "Todo está abierto y seguirá abierto. Te matriculaste pronto."),
        "settings.full.owned": row("Bought. Everything is open.", "Satın alındı. Her şey açık.", "Alınıb. Hər şey açıqdır.", "Куплено. Всё открыто.", "Comprado. Todo está abierto."),
        "settings.full.unknown": row("Everything is open.", "Her şey açık.", "Hər şey açıqdır.", "Всё открыто.", "Todo está abierto."),
        "settings.full.see": row("See what is inside", "İçinde ne var, bak", "İçində nə var, bax", "Посмотреть, что внутри", "Ver qué incluye"),

        // Reminder
        "remind.title": row("Daily Exam reminder", "Günlük Sınav hatırlatması", "Gündəlik imtahan xatırlatması", "Напоминание об экзамене дня", "Recordatorio del Examen diario"),
        "remind.time": row("Time", "Saat", "Saat", "Время", "Hora"),
        "remind.offer": row("Remind me tomorrow", "Yarın hatırlat", "Sabah xatırlat", "Напомнить завтра", "Recuérdamelo mañana"),
        "remind.denied": row("Notifications are off for Ink & Irony in iOS Settings.", "Ink & Irony bildirimleri iOS Ayarları'nda kapalı.", "Ink & Irony bildirişləri iOS Parametrlərində söndürülüb.", "Уведомления Ink & Irony выключены в Настройках iOS.", "Las notificaciones de Ink & Irony están desactivadas en Ajustes de iOS."),
        "remind.line.1": row("Today's word is on the desk.", "Bugünün kelimesi masada.", "Bugünkü söz masadadır.", "Слово дня уже на парте.", "La palabra de hoy está en el pupitre."),
        "remind.line.2": row("One word. Six lives. The red pen is ready.", "Bir kelime. Altı can. Kırmızı kalem hazır.", "Bir söz. Altı can. Qırmızı qələm hazırdır.", "Одно слово. Шесть жизней. Красная ручка готова.", "Una palabra. Seis vidas. El bolígrafo rojo está listo."),
        "remind.line.3": row("Attendance is being taken.", "Yoklama alınıyor.", "Davamiyyət yoxlanılır.", "Идёт перекличка.", "Estoy pasando lista."),

        // Accessibility
        "a11y.blank": row("blank", "boş", "boş", "пусто", "vacío"),
        "a11y.correct": row("{0}, correct", "{0}, doğru", "{0}, düzgün", "{0}, верно", "{0}, correcta"),
        "a11y.wrong": row("{0}, wrong", "{0}, yanlış", "{0}, səhv", "{0}, неверно", "{0}, incorrecta"),
        "a11y.grade": row("Grade {0}", "Not {0}", "Qiymət {0}", "Оценка {0}", "Nota {0}"),
        "a11y.ink": row("{0} ink drops", "{0} mürekkep damlası", "{0} mürəkkəb damcısı", "Чернил: {0}", "{0} gotas de tinta"),
        "a11y.nextWord": row("Next word", "Sonraki kelime", "Növbəti söz", "Следующее слово", "Siguiente palabra"),
        "a11y.notPlayed": row("Not played yet", "Henüz oynanmadı", "Hələ oynanmayıb", "Ещё не сыграно", "Aún sin jugar"),
        "a11y.pattern": row("{0} hits, {1} misses", "{0} isabet, {1} hata", "{0} düz, {1} səhv", "Верно: {0}, ошибок: {1}", "{0} aciertos, {1} fallos"),
        "a11y.word": row("Word: {0}", "Kelime: {0}", "Söz: {0}", "Слово: {0}", "Palabra: {0}"),
    ]
}
