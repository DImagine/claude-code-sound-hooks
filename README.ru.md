# Claude Code Sound Hooks

Звуковые уведомления для [Claude Code](https://docs.anthropic.com/en/docs/claude-code) на Windows.

Никогда не пропустите момент, когда Claude закончил отвечать, столкнулся с ошибкой или ждёт вашего внимания — даже если вы переключились на другое окно.

> **Дисклеймер.** Этот проект создан с помощью ИИ на основе рабочей конфигурации автора и адаптирован для публикации с минимальными правками. В текущем виде проект не тестировался. Вы можете использовать его на свой страх и риск — или просто откройте этот репозиторий в Claude Code и попросите его установить хуки самостоятельно. Он справится.

## Возможности

- **4 звуковых события** — завершение ответа, ошибка инструмента, запрос разрешения, уведомление
- **Динамическая громкость** — чем дольше Claude думал, тем громче уведомление (линейная интерполяция)
- **Wake-up Bluetooth/USB колонок** — перед основным звуком проигрывается тишина, чтобы разбудить уснувшие колонки
- **Нативный Windows** — PowerShell + MCI API (`winmm.dll`), без внешних зависимостей

## Как это работает

| Событие | Скрипт | Звук | Описание |
|---|---|---|---|
| `UserPromptSubmit` | `save-time.ps1` | — | Сохраняет timestamp начала ответа |
| `Stop` | `play-stop.ps1` | `finished.wav` | Claude закончил отвечать |
| `PostToolUseFailure` | `play-error.ps1` | `error.wav` | Вызов инструмента упал с ошибкой |
| `PermissionRequest` | `play-wait.ps1` | `wait.wav` | Запрос разрешения на действие |
| `Notification` | `play-wait.ps1` | `wait.wav` | Claude отправил уведомление |

### Динамическая громкость (play-stop.ps1)

Громкость звука завершения зависит от времени ответа:

```
Время ответа          Громкость
0 сек ─────────────── 7%  ($minVolume)
      ╲ линейная
       ╲ интерполяция
15 сек ────────────── 30% ($maxVolume)
>15 сек ───────────── 30% (потолок)
```

Настраивается через переменные в начале скрипта: `$minSeconds`, `$maxSeconds`, `$minVolume`, `$maxVolume`.

## Установка

### Автоматическая

```powershell
git clone https://github.com/DImagine/claude-code-sound-hooks.git
cd claude-code-sound-hooks
powershell -ExecutionPolicy Bypass -File install.ps1
```

Скрипт скопирует файлы в `~/.claude/hooks/sounds/` и добавит хуки в `~/.claude/settings.json`.

### Ручная

1. Скопируйте содержимое `sounds/` и `hooks/` в `~/.claude/hooks/sounds/`:

```
~/.claude/hooks/sounds/
├── finished.wav
├── error.wav
├── wait.wav
├── silent.wav
└── hooks/
    ├── save-time.ps1
    ├── play-stop.ps1
    ├── play-error.ps1
    └── play-wait.ps1
```

2. Добавьте в `~/.claude/settings.json` секцию `hooks` из файла [settings.example.json](settings.example.json), заменив пути на актуальные.

> **Важно:** все хуки требуют `"shell": "powershell"` — без этого Claude Code запустит скрипт через bash, который не умеет выполнять `.ps1`.

## Настройка

Отредактируйте переменные в начале каждого скрипта:

| Параметр | Файл | По умолчанию | Описание |
|---|---|---|---|
| `$volume` | `play-error.ps1`, `play-wait.ps1` | `300` (30%) | Громкость звука (0–1000) |
| `$minSeconds` | `play-stop.ps1` | `0` | Минимальное время ответа для звука |
| `$maxSeconds` | `play-stop.ps1` | `15` | Время, после которого громкость максимальна |
| `$minVolume` | `play-stop.ps1` | `70` (7%) | Громкость для коротких ответов |
| `$maxVolume` | `play-stop.ps1` | `300` (30%) | Громкость для длинных ответов |

### Замена звуков

Замените `.wav` файлы в `sounds/` на свои. Формат: WAV (рекомендуется), также поддерживаются MP3 и другие форматы через MCI `mpegvideo`.

## Технические детали

### Почему MCI, а не SoundPlayer?

- `System.Media.SoundPlayer` — не поддерживает управление громкостью
- `System.Windows.Media.MediaPlayer` (WPF) — нестабильное воспроизведение в CLI-контексте
- **MCI** (`winmm.dll`) — нативный Windows API, поддерживает громкость, работает надёжно

### Почему silent.wav?

Bluetooth и USB колонки переходят в спящий режим при отсутствии аудиопотока. Проигрывание тишины на нулевой громкости активирует аудиоканал и будит колонки перед основным звуком. `[Console]::Beep()` для этого не подходит — не проходит через Bluetooth.

### Почему `CharSet.Auto`?

Вариант с явным вызовом `mciSendStringW` не работает в PowerShell. `CharSet.Auto` корректно выбирает Unicode-версию функции.

## Возможные проблемы

### Хуки не срабатывают (нет звука)

Наиболее вероятная причина — **PowerShell Execution Policy** запрещает запуск `.ps1` скриптов. Проверьте текущую политику:

```powershell
Get-ExecutionPolicy -List
```

Если `CurrentUser` установлен в `Restricted` или `Undefined`, разрешите запуск скриптов:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

> **Примечание.** Установщик (`install.ps1`) уже использует флаг `-ExecutionPolicy Bypass` в командах хуков, что должно обходить эту проблему. Но если вы настраивали хуки вручную с параметром `"shell": "powershell"`, скрипты будут подчиняться системной политике выполнения.

## Требования

- Windows 10/11
- PowerShell 5.1+ (предустановлен в Windows)
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) с поддержкой хуков

## Благодарности

Звуковые файлы из пака `claude-created` проекта [BMayhew/claude-sound-hooks](https://github.com/BMayhew/claude-sound-hooks).

## Лицензия

[MIT](LICENSE)
