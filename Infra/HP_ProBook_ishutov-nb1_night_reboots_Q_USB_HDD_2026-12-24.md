# HP ProBook 445 G7 (`ishutov-nb1`): ночные аварийные перезагрузки и USB-диск `Q:`

**Дата разбора:** 24 декабря 2026 г.  
**Хост:** `ishutov-nb1` · HP ProBook 445 G7 · Windows 10 Pro 22H2 (`10.0.19045`) · AMD Ryzen 5 4500U  
**BIOS:** HP S79 Ver. 01.25.00 (08.06.2026)  
**ОЗУ на момент разбора:** 64 ГБ = 2 × Kingston `KF3200C20S4/32GX` DDR4-3200  
**Том `Q:`:** метка `USB-46`, NTFS, корпус Transcend StoreJet, внутри HDD `WDC WD10JPVX-22JC3T0`

Это рабочая записка по инциденту 22–24 декабря 2026 г. Наблюдения отделены от выводов. Причина ночных падений **не доказана дампом**: оба ночных сбоя дамп не записали.

На момент записи этой заметки последняя загрузка Windows — **24.12.2026 00:01**. Правила питания USB/`DISKIDLE` уже действуют и повторно проверены. Обычная перезагрузка после смены типа дампа **ещё не выполнялась**.

---

## 1. Правила настройки, которые нужно сохранять

Пока к ноутбуку подключён HDD `Q:` в корпусе StoreJet:

1. **Windows не должна снимать питание с USB-порта.** Временное отключение USB-порта запрещено и от сети, и от батареи.
2. **У StoreJet и USB-хабов на его пути снята галка** «Разрешить отключение этого устройства для экономии энергии».
3. **Жёсткий диск по простою не отключать:** `DISKIDLE = 0` (никогда) от сети и от батареи.
4. **Штатный standby самого HDD не отключать.** Если к `Q:` не обращаются, диск имеет право сам остановить пластины (`APM 96`). Это не то же самое, что снятие USB-питания.
5. **Отключать `Q:` только через безопасное извлечение.** Живое выдёргивание кабеля снова даст аварийную парковку головок и грязный NTFS.
6. **Не возвращать энергосбережение USB** «как было в HP Optimized», пока StoreJet остаётся постоянно подключённым.
7. **Дамп после синего экрана — малый** (`CrashDumpEnabled = 3`, каталог `C:\Windows\Minidump`). После смены типа дампа нужна одна обычная перезагрузка.
8. **Грязный том `Q:` сначала копировать, потом чинить.** `chkdsk` на грязном USB-HDD без копии нужных данных не запускать.
9. **Сон ноутбука этими правилами не отменяется.** На момент настройки сон по простою оставался 20 минут от сети. Если нужно, чтобы ночью машина не засыпала, это отдельное решение.

Штатный standby HDD после простоя допустим: первое открытие `Q:` может на секунду задержаться, пока пластины раскрутятся.

---

## 2. Что случилось

Две ночи подряд ноутбук оказался перезагружен. Это были **не** плановые перезагрузки Windows Update: событий `User32 1074` нет.

| Ночь | Что видно | Загрузка ОС |
|---|---|---|
| 22 → 23 декабря | последняя успешная задача SyncBackPro `AI Skills` в 21:41; журнал Windows пишет неожиданную остановку около 21:43 | 22.12.2026 22:11 |
| 23 → 24 декабря | SyncBackPro успешно закончил задачу в **23:57**; журнал Windows пишет неожиданную остановку в 23:34 | 24.12.2026 00:01 |

Запись Event Log `6008` «остановка в 23:34» для второй ночи **запаздывает**: прикладной лог SyncBackPro доказывает, что Windows работала как минимум до 23:57. Фактическое падение второй ночи — между 23:57 и 00:01.

В обоих случаях после загрузки:

- `Microsoft-Windows-Kernel-Power` Event ID `41`;
- `BugcheckCode = 292` = `0x124` `WHEA_UNCORRECTABLE_ERROR`;
- параметр 1 = `0x10` — источник ошибки **Device driver**;
- параметры 2–4 = 0;
- `BugcheckInfoFromEFI = true` — код сбоя сохранила прошивка, потому что Windows не смогла нормально записать дамп;
- `volmgr` Event ID `161`: не удалось создать файл дампа;
- `SleepInProgress = 0`, долгое нажатие кнопки питания не зафиксировано.

Тот же `0x124` / `0x10` / EFI уже был **13.11.2026 20:30** и **15.11.2026 12:00**.

Отдельный класс сбоев: неожиданные остановки 26.11 09:59, 02.12 09:32, 08.12 09:25, 09.12 14:33, 11.12 09:22 с `BugcheckCode = 0`. Это другой класс, чем подписанный `0x124`. 02.12 есть ненулевой `PowerButtonTimestamp`.

После ночных загрузок том `Q:` был **Dirty / Full Repair Needed**. Утром 24.12 после исправления том снова `Healthy`, `NOT Dirty`.

---

## 3. Что это не было

- Не плановое завершение работы и не запрос установщика Visual C++ от 23.12 18:23: тот установщик просил перезагрузку, но ночной сбой имеет сигнатуру BSOD `0x124`.
- Не ошибка контроллера системного NVMe: за 90 дней у `stornvme` / `storahci` нет событий. Системный диск — `Samsung SSD 990 EVO Plus 1TB`, прошивка `2B2QKXG7`, том `C:` Healthy.
- Не доказанный отказ пластин HDD `Q:`: SMART overall-health **PASSED**, pending = 0, uncorrectable = 0, журнал ошибок SMART пуст.
- SyncBackPro `AI Skills` (`D:\Users\Ilya\OneDrive\AI_skills\` → Google Drive `\AI SKILLS\`) во второй вечер завершался успешно каждые ~30 минут; последняя задача закончилась в 23:57 без ошибки. Это не журнал ночного сбоя.

---

## 4. Карта дисков на `ishutov-nb1`

| Том | Устройство | Шина | Роль |
|---|---|---|---|
| `C:` | Samsung SSD 990 EVO Plus 1TB | NVMe | система, файл подкачки `C:\pagefile.sys` 64 ГиБ |
| `D:` | Samsung SSD 870 EVO 1TB | SATA | данные |
| `S:` | Samsung SSD 860 EVO M.2 | USB `VID_174C&PID_55AA` | SSD-1Tb |
| `Q:` | StoreJet Transcend, внутри WD10JPVX | USB `VID_174C&PID_5106` | USB-46 |

Цепочка `Q:`:

```
ROOT_HUB30\5&1648934&0&0
  └─ USB\VID_2109&PID_0815  SuperSpeed-хаб VIA
       └─ USB\VID_174C&PID_5106  StoreJet, serial моста _____WD-WX21EC3EM487
            └─ USBSTOR\DISK&VEN_STOREJET&PROD_TRANSCEND
                 том Q:\  метка USB-46
```

Рядом на том же хабе есть USB 2.0-сторона `USB\VID_2109&PID_2815`.

Другие диски USB/SATA в разборе SMART `Q:` не подменяют: `S:` — отдельный SSD в USB-корпусе.

---

## 5. USB-диск `Q:` до и после ремонта тома

### 5.1. Что наблюдалось до ремонта

С 14.12 по вечер 22.12 на USB-HDD регулярно были:

- `disk` Event ID `51` — ошибка устройства во время операции страничного обмена;
- `Ntfs` Event ID `50` / `140` — срыв отложенной записи и журнала транзакций на `Q:`;
- `Ntfs` Event ID `98` — том нужно перевести в автономный режим для полной проверки.

Примеры пачек: 14.12 15:56, 15.12 07:37, 16.12 05:07, 21.12 17:45, 22.12 00:55, 22.12 06:56, 22.12 22:29. Пачка 22.12 22:29 уже после первой ночной загрузки 22:11. 21.12 срыв записи затронул `Q:\iwork-2.GH\tikzarium\...` и `$Mft`. 22.12 06:56 срыв записи затронул `Q:\$Mft`.

23.12 в 11:17 был live dump USB:

- `LiveKernelEvent` Code `144`, Parameter 1 = `1009` (в сигнатуре WER: `P1: 144 P2: 1009`);
- файл `C:\windows\LiveKernelReports\USBXHCI\USBXHCI-20261223-1117.dmp`;
- смысл `0x1009`: команда xHCI не завершилась после timeout abort. Это сброс USB-стека без обязательного BSOD.

Ранее были `LiveKernelEvent` Code `144`, Parameter 1 = `3003` (устройство USB не прошло enumeration): 25.11 17:16 и 07.12 09:02, дампы `USBHUB3`.

Днём при живой работе с `Q:` пользователь ошибок не видел. Это совместимо с редкими обрывами USB/питания и с тем, что SMART не показывает текущий отказ чтения.

### 5.2. SMART 24.12.2026 09:25, после ремонта тома

Снято через `smartctl 7.5`, `-d sat`, устройство `/dev/sdd` = `PhysicalDrive3`.

| Поле | Значение |
|---|---|
| Model Family | Western Digital Blue Mobile |
| Device Model | `WDC WD10JPVX-22JC3T0` |
| Serial | `WD-WX21EC3EM487` |
| Firmware | `01.01A01` |
| Capacity | 1.00 TB, 5400 rpm, 512 logical / 4096 physical |
| SATA | 3.0 Gb/s текущий режим (устройство заявлено как 6.0) |
| SMART health | **PASSED** |
| Power_On_Hours | 2670 |
| Power_Cycle_Count | 993 |
| Start_Stop_Count | 13871 |
| Load_Cycle_Count | 23626 |
| Power-Off_Retract_Count | **702** |
| Reallocated_Sector_Ct | **5** |
| Reallocated_Event_Count | 5 |
| Current_Pending_Sector | 0 |
| Offline_Uncorrectable | 0 |
| UDMA_CRC_Error_Count | 1 |
| Raw_Read_Error_Rate raw | 2, normalized 200 |
| G-Sense_Error_Rate raw | 4639, normalized 001, threshold 000 |
| Temperature | 35 °C сейчас; lifetime min/max 14/52 °C |
| Error log | No Errors Logged |
| Self-test log | самотестов не было |
| APM | **96** (intermediate with standby) |
| Write cache | Enabled |

Чтение SMART:

- 5 переназначенных секторов — единственный след износа поверхности. Для WD порог ещё далеко: normalized 200 при threshold 140. Пока pending = 0, дневное чтение файлов может оставаться нормальным.
- 702 аварийные парковки при 993 включениях — след внезапного пропадания питания или USB-связи, а не «диск сыпется при каждом чтении».
- 13 871 start/stop при 993 power cycle — диск часто останавливал пластины и снова раскручивался.
- Грязный NTFS после ночных сбоев объясняется обрывом записи, а не текущим SMART FAIL.

24.12 около 09:34 диск уже был в **STANDBY**: `smartctl -n standby` завершился с `Device is in STANDBY mode`. USB-том при этом оставался Online / Healthy. В SMART-дампе 09:25:43 поле SCT `Device State` тоже было `Stand-by (1)`.

---

## 6. Рабочая версия причины ночных падений

Наблюдаемая цепочка:

1. Ноутбук падал с `0x124`, источник — драйвер устройства.
2. Дамп не записался, код сохранился в EFI.
3. Для `0x124` / `0x10` известный путь Windows — `storport` помечает накопитель отказавшим после неудачного сброса; если отказал диск, с которого пишется дамп, дампа нет.
4. Системный NVMe за 90 дней молчит. USB-HDD `Q:` до ремонта тома регулярно терял запись, том становился грязным, USB xHCI 23.12 не дождался своей команды.
5. Windows имела право усыплять USB и отключать диск по простою. Днём диск крутится, потому что к нему обращаются; ночью и в простое питание/линк могли сниматься.

Это **сильная рабочая версия**, не приговор конкретному диску: без minidump нельзя назвать точный стек `storport` / USB / иного драйвера.

Запасной риск, не проверенный отдельно: в машине 64 ГБ, сервисная документация HP для ProBook 445 G7 указывает максимум 32 ГБ. Если ночные `0x124` продолжатся при постоянно питаемом и исправном `Q:`, этот риск проверять следующим.

---

## 7. Что изменено 24.12.2026 утром

### 7.1. Малый дамп памяти

Было: `CrashDumpEnabled = 2` (дамп ядра), `DumpFile = %SystemRoot%\MEMORY.DMP`. Последний успешный `MEMORY.DMP` — 18.08.2026, 958 680 590 байт. Каталога актуальных minidump после ночных сбоев не было.

Стало:

- `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl\CrashDumpEnabled = 3`
- `Win32_OSRecoveryConfiguration.DebugInfoType = 3`
- `MinidumpDir = %SystemRoot%\Minidump`
- `AutoReboot = 1` сохранён
- каталог `C:\Windows\Minidump` существует

Чтобы Windows точно писала уже малый дамп, нужна **одна обычная перезагрузка** после этой смены. На момент записи заметки эта перезагрузка ещё не сделана: последняя загрузка остаётся 24.12.2026 00:01. Каталог `C:\Windows\Minidump` уже есть; новых файлов в нём нет.

### 7.2. Питание USB и диска

Схема: `HP Optimized (рекомендуется)`, GUID `8759706d-706b-4c22-b2ec-f91e1ef6ed38`.

Было:

| Параметр | От сети | От батареи |
|---|---|---|
| USB selective suspend | разрешено (`1`) | разрешено (`1`) |
| Отключать жёсткий диск через | 1200 с | 600 с |
| StoreJet / хабы: галка энергосбережения | включена | включена |

Стало 24.12.2026 около 09:32:

| Параметр | От сети | От батареи |
|---|---|---|
| USB selective suspend | **запрещено (`0`)** | **запрещено (`0`)** |
| Отключать жёсткий диск через | **0 = никогда** | **0 = никогда** |

`MSPower_DeviceEnable.Enable = False` и `PnPCapabilities = 24` выставлены для:

- `USB\VID_174C&PID_5106\_____WD-WX21EC3EM487` — StoreJet `Q:`
- `USB\VID_2109&PID_0815\MSFT30000000001` — SuperSpeed-хаб на пути `Q:`
- `USB\VID_2109&PID_2815\MSFT20000000001` — USB 2.0-сторона того же хаба
- `USB\ROOT_HUB30\5&1648934&0&0` — корневой хаб этой ветки

В `Device Parameters` этих устройств записаны нули: `SelectiveSuspendEnabled`, `EnhancedPowerManagementEnabled`, `AllowIdleIrpInD3`, `DeviceSelectiveSuspended`.

После применения `Q:` остался Online / Healthy.

Сон ноутбука **не менялся**: 20 минут от сети, 15 минут от батареи. Гибернация: 72 часа от сети, 24 часа от батареи. Схема по-прежнему `HP Optimized`.

APM самого HDD **не менялся**: остаётся 96.

---

## 8. Как проверить, что правила живы

От администратора не обязательно для чтения схемы; для SMART USB-диска нужны права администратора.

```powershell
powercfg /getactivescheme
powercfg /query SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226
powercfg /query SCHEME_CURRENT SUB_DISK DISKIDLE

Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable |
  Where-Object { $_.InstanceName -match 'VID_174C&PID_5106|VID_2109&PID_0815|VID_2109&PID_2815|ROOT_HUB30\\5&1648934' } |
  Select-Object InstanceName, Enable

Get-Volume -DriveLetter Q | Format-List HealthStatus, OperationalStatus, FileSystemLabel
fsutil dirty query Q:

reg query "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v CrashDumpEnabled
```

Ожидание:

- USB selective suspend: `0x00000000` / `0x00000000`
- `DISKIDLE`: `0x00000000` / `0x00000000`
- у четырёх устройств выше `Enable = False`
- `Q:` Healthy, не Dirty
- `CrashDumpEnabled = 0x3`

SMART:

```powershell
& 'C:\Program Files\smartmontools\bin\smartctl.exe' -d sat -x /dev/sdd
```

Если диск в standby, чтение `-x` само его разбудит. Для проверки «спит ли он сам» без пробуждения:

```powershell
& 'C:\Program Files\smartmontools\bin\smartctl.exe' -d sat -n standby -i /dev/sdd
```

`Device is in STANDBY mode` означает штатный сон пластин, а не снятие USB-питания.

---

## 9. Как повторить настройки, если схема или устройство откатились

PowerShell **от администратора**:

```powershell
# USB selective suspend: запретить
powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
powercfg /setdcvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0

# Не отключать жёсткий диск по простою
powercfg /setacvalueindex SCHEME_CURRENT SUB_DISK DISKIDLE 0
powercfg /setdcvalueindex SCHEME_CURRENT SUB_DISK DISKIDLE 0
powercfg /setactive SCHEME_CURRENT

# Малый дамп
reg add "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v CrashDumpEnabled /t REG_DWORD /d 3 /f
reg add "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v MinidumpDir /t REG_EXPAND_SZ /d "%SystemRoot%\Minidump" /f
```

Галку энергосбережения устройств снимать у StoreJet и хабов из раздела 7.2. Одного запрета USB selective suspend в схеме питания недостаточно: устройство может сохранить свою галку.

После смены `CrashDumpEnabled` перезагрузить Windows один раз.

---

## 10. Что смотреть, если ночные падения повторятся

1. Есть ли новый файл в `C:\Windows\Minidump`. Без него снова не будет точного стека.
2. Снова ли `Kernel-Power 41` с `0x124` / `0x10`.
3. Появились ли снова `disk 51` / `Ntfs 50/140/98` по `Q:`.
4. Не вернулись ли USB selective suspend и галки энергосбережения после обновления драйвера, схемы HP или переподключения StoreJet в другой порт/хаб.
5. Не сменился ли родительский хаб `Q:`. Правила раздела 7.2 привязаны к текущей цепочке `VID_2109` + `ROOT_HUB30\5&1648934`.
6. Если `Q:` стабилен, питание USB не снимается, а `0x124` продолжается — следующий кандидат для проверки: 64 ГБ ОЗУ сверх документированного максимума HP 32 ГБ, плюс диагностика HP UEFI / MemTest86.

Не считать доказательством отказа HDD один только грязный том после аварийной перезагрузки: NTFS на USB-HDD пачкается и от обрыва питания.
