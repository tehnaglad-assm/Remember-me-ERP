<meta name="google-site-verification" content="9f6RcBpnfdOAm7E9WBhUcWwJ-47rFLK6pfy6y8t-TlM" />
<link rel="icon" type="image/png" href="asm-badge.png" />

# Remember me (10.713) — Програма для управління підприємством, обліку та первинних документів

**Remember me** — легка, швидка та автономна програма для автоматизації малого та середнього бізнесу, виробництва, сервісних центрів і торгівлі (керівник підприємства, менеджери, майстри, відділ закупівель, діловоди). Проста та доступна **альтернатива 1С / BAS** без щомісячної підписки, складного впровадження та платного обслуговування.

📥 **[ЗАВАНТАЖИТИ ОСТАННЮ ВЕРСІЮ 10.713 (Releases)](https://github.com/tehnaglad-assm/Remember-me-ERP/releases)**

📂 **[Вихідний код версії 10.710 / Source code of v10.710](https://github.com/tehnaglad-assm/Remember-me-ERP/tree/main/Source_Commented)** · 📄 **[Ліцензія MIT / License](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/LICENSE)** · ⚠️ **[Застереження / Disclaimer](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/DISCLAIMER.md)**

<!-- 📦 **[Дзеркало завантаження та вихідний код модуля БД на SourceForge](https://sourceforge.net/projects/remember-me-erp/)** -->

<div style="border-left:4px solid #bf8700;background:#fff8c5;color:#1f2328;padding:10px 16px;border-radius:6px;margin:16px 0;">
<strong>ℹ️ UA: Вихідний код, розміщений у цьому репозиторії, відповідає версії 10.710 і призначений лише для збирання та вивчення саме цієї версії. Актуальна версія програми — 10.713 (інсталятор у розділі Releases); її вихідний код не публікується.</strong><br><br>
<strong>ℹ️ EN: The source code in this repository corresponds to version 10.710 and is provided only for building and studying that version. The current program version is 10.713 (installer in Releases); its source code is not published.</strong><br><br>
<strong>ℹ️ RU: Исходный код в этом репозитории соответствует версии 10.710 и предназначен только для сборки и изучения именно этой версии. Актуальная версия программы — 10.713 (установщик в разделе Releases); её исходный код не публикуется.</strong>
</div>

### ⚡ Технологічна перевага: Чистий Асемблер (Pure Assembly)
* **UA:** Програма повністю написана на **чистому асемблері (Win32 API)** без громіздких фреймворків та сторонніх бібліотек. Завдяки цьому дистрибутив займає всього **~2.8 МБ**, система миттєво запускається, споживає мінімум оперативної пам'яті та стабільно працює навіть на старих офісних ПК.
* **EN:** Written entirely in **pure Assembly (Win32 API)** without heavy frameworks or third-party bloatware. This keeps the installer around **2.8 MB**, ensuring instant startup, minimal RAM usage, and smooth performance even on older office hardware.
* **RU:** Программа полностью написана на **чистом ассемблере (Win32 API)** без громоздких фреймворков и сторонних библиотек. Благодаря этому дистрибутив весит всего **~2.8 МБ**, система мгновенно запускается, потребляет минимум оперативной памяти и стабильно работает даже на старых офисных ПК.

---

## 🆕 Що нового у версії 10.713 / What's new / Что нового (порівняно з 10.710)

**UA**

* **Копія документів у Word (.doc):** усі документи (рахунок, акт, лист, наказ, накладна, ТТН та ін.) можна одночасно зберігати у форматі Word. Прапорець у «Налаштуваннях програми», за замовчуванням увімкнено. У списках «Створені файли» та «Вкладення» показується один файл — .doc або .html; відкриття одним кліком.
* **Контрагенти:** довге «Найменування» (до 299 знаків), кнопка «Видалити контрагента» (право «Адміністратор»), «Діяльність» мовою інтерфейсу, три каскадні фільтри «Перегляд».
* **Аналітика закупівель:** «Вивести у файл» та список «Закупівлі» (фільтр за «Моя Фірма»).
* **Підказки** до всіх випадних списків і таблиць; прокручування колесом миші над розкритим списком.
* **Розумний пошук у списках:** без урахування регістру, е = ё, и = й, і = ї та інші подібні літери.
* **Пароль майстра** та захист автономного режиму / права «Адміністратор» на мережевій базі (клієнт–сервер).
* **«Поточний бюджет виробництва»:** правка суми «Внесено» прямо в клітинці; «Контроль за виконанням» у наказах.
* Виправлено відображення «Перегляду» контрагентів при запуску; оновлено довідку F1 (перегляд і відкриття документів, Word).

**EN**

* **Word (.doc) copy of every document:** invoice, act, letter, order, delivery note, TTN, etc. can be saved in Word format at the same time. A checkbox in Program Settings, on by default. The "Created files" and "Attachments" lists show a single file — .doc or .html — opened with one click.
* **Counterparties:** long "Name" field (up to 299 characters), "Delete counterparty" button (Administrator right), "Activity" in the interface language, three cascading "View" filters.
* **Purchase analytics:** "Export to file" and a "Purchases" list (filtered by "My Company").
* **Tooltips** on all drop-down lists and tables; mouse-wheel scrolling over an open list.
* **Smart list search:** case-insensitive, е = ё, и = й, і = ї and other look-alike letters.
* **Master password** and protection of stand-alone mode / the "Administrator" right on a network database (client–server).
* **"Current Production Budget":** edit the "Paid in" amount directly in the cell; "Execution control" in Orders.
* Fixed the counterparty "View" display at start-up; F1 help updated (viewing and opening documents, Word).

**RU**

* **Копия документов в Word (.doc):** все документы (счёт, акт, письмо, приказ, накладная, ТТН и др.) можно одновременно сохранять в формате Word. Флажок в «Настройках программы», по умолчанию включён. В списках «Созданные файлы» и «Вложения» показывается один файл — .doc или .html; открытие одним щелчком.
* **Контрагенты:** длинное «Наименование» (до 299 знаков), кнопка «Удалить Контрагента» (право «Администратор»), «Деятельность» на языке интерфейса, три каскадных фильтра «Просмотр».
* **Аналитика Закупок:** «Вывести в файл» и список «Закупки» (фильтр по «Моя Фирма»).
* **Подсказки** у всех выпадающих списков и таблиц; прокрутка колесом мыши над раскрытым списком.
* **Умный поиск в списках:** без учёта регистра, е = ё, и = й, і = ї и другие похожие буквы.
* **Пароль мастера** и защита автономного режима / права «Администратор» на сетевой базе (клиент–сервер).
* **«Текущий Бюджет Производства»:** правка суммы «Внесено» прямо в ячейке; «Контроль за исполнением» в «Приказах».
* Исправлено отображение «Просмотра» контрагентов при запуске; обновлена справка F1 (просмотр и открытие документов, Word).

---

## Основні можливості (Українською)

Програма не замінює бухгалтерський облік, а охоплює операційну роботу навколо нього: оформлення первинних бухгалтерських документів, розрахунки за замовленнями, підготовку даних для бухгалтера й аналітичну роботу за підсумками діяльності підприємства.

* **Повний цикл документів:** заявка, комерційна пропозиція (КП), рахунок на оплату, поставки, закупівлі, складський облік, розрахунок зарплати та діловодство. Кожен документ можна зберегти й у форматі **Word (.doc)**.
* **Два режими роботи (версія 10.713, Off-line & Client-Server):** автономна робота на одному ПК або спільна робота кількох робочих місць з однією базою через звичайну спільну папку (Google Диск, OneDrive, Dropbox, Nextcloud/ownCloud, Mega, Syncthing або папку в локальній мережі). Окремий виділений сервер і платні хмарні сервіси не потрібні.
* **Схема «майстер і клієнти»:** клієнти вносять записи у власні бази, а майстер збирає їх і розсилає всім зміни (автоматично за розкладом або вручну по кнопці). Разом із записами передаються вкладення (файли документів).
* **Безпека та контроль:** шифрування пакетів AES із загальним паролем, перевірка цілісності, розмежування прав кожного клієнта, пароль майстра, захист від одночасного запуску двох майстрів.
* **Розумне вікно конфліктів:** автоматично виявляє дублі рахунку на КП, переплати, списання більше залишку складу чи замовлення, відвантаження більше залишку.
* **Багатомовність «на льоту»:** миттєве перемикання інтерфейсу між українською (**UA**), російською (**RU**) та англійською (**EN**) мовами.
* **Мінімальні системні вимоги:** інсталятор займає всього ~2.8 МБ, працює швидко навіть на слабких ПК під управлінням Windows.

---

## English Summary

**Remember me (v10.713 Off-line & Client-Server)** is a lightweight Windows ERP/CRM desktop application (~2.8 MB) for small and medium businesses: order tracking, quotes, invoices, inventory/warehouse management, procurement, payroll, and document workflow. Every document can also be saved as a Word (.doc) file.

* **Serverless Client-Server Sync:** Collaborate across multiple workstations via shared folders (Google Drive, OneDrive, Dropbox, Nextcloud, Syncthing, or LAN) with AES packet encryption, a master password and conflict resolution.
* **Instant Multi-language UI:** Switch between Ukrainian, Russian, and English on the fly.

---

## Описание на русском языке

**Remember me (версия 10.713 Off-line & Client-Server)** — программа для управленческого и складского учёта, оформления первичных документов (заявка, коммерческое предложение, счёт, поставки, закупки, склад, зарплата, делопроизводство) и контроля заказов. Каждый документ можно сохранить и в формате Word (.doc).

* Работает локально или в режиме **клиент-сервер без выделенного сервера** (синхронизация через Google Диск, OneDrive, Dropbox, Nextcloud, Syncthing или локальную сеть).
* Поддерживает шифрование обмена AES, пароль мастера, гибкие права доступа пользователей и разрешение конфликтов при одновременной работе.
* Отличная лёгкая альтернатива громоздким учётным системам (1С и аналогам) для малого бизнеса и производства.

---

## Як завантажити та встановити / Download

1. Перейдіть у розділ **[Releases](https://github.com/tehnaglad-assm/Remember-me-ERP/releases)**.
2. Завантажте інсталятор **`Remember_Setup_10.713.exe`** (клієнт-серверна версія) та інструкцію з налаштування синхронізації (`Remember_me_GoogleDisk_instrukciya_uk.docx`).
3. За бажанням перевірте контрольну суму інсталятора, див. нижче.
4. Запустіть інсталятор на ПК з ОС Windows.

<div style="border-left:4px solid #0969da;background:#ddf4ff;color:#1f2328;padding:10px 16px;border-radius:6px;margin:16px 0;">
<strong>ℹ️ Інсталятор поки не має цифрового підпису, тому Windows SmartScreen може показати попередження «невідомий видавець». Це нормально для нових програм без підпису.</strong><br><br>
<strong>ℹ️ EN: The installer is not code-signed yet, so Windows SmartScreen may show an "unknown publisher" warning. This is normal for new unsigned programs.</strong><br><br>
<strong>ℹ️ RU: Установщик пока не имеет цифровой подписи, поэтому Windows SmartScreen может показать предупреждение «неизвестный издатель». Это нормально для новых программ без подписи.</strong>
</div>

### Перевірка контрольної суми / Verify the download

Щоб переконатися, що файл завантажено без змін, порівняйте його контрольну суму SHA-256 з цим значенням (для `Remember_Setup_10.713.exe`):

```
ae31bd1b38f6af59f95d213cd33c1f25dbc2ef5ace883563b5c1ac75619e52da
```

Для перевірки нічого встановлювати не потрібно: команди `certutil` і PowerShell (`Get-FileHash`) вбудовані в Windows.

1. Відкрийте папку із завантаженим файлом у Провіднику.
2. Клацніть мишею в адресний рядок Провідника (угорі), введіть `cmd` і натисніть Enter. Відкриється чорне вікно командного рядка, яке не закриється саме.
3. Введіть команду та натисніть Enter:

```
certutil -hashfile Remember_Setup_10.713.exe SHA256
```

4. У вікні з'явиться довгий рядок із 64 символів. Порівняйте його із значенням вище (регістр літер не має значення).

Якщо вікно відкривається та одразу зникає, збережіть результат у файл і відкрийте його:

```
certutil -hashfile Remember_Setup_10.713.exe SHA256 > SHA.txt
notepad SHA.txt
```

Те саме в PowerShell: у кроці 2 введіть в адресному рядку `powershell` замість `cmd`, а команда буде такою:

```
Get-FileHash .\Remember_Setup_10.713.exe -Algorithm SHA256
```

**EN:** Nothing needs to be installed: `certutil` and PowerShell are built into Windows. Open the folder with the downloaded file, type `cmd` in the Explorer address bar and press Enter, then run `certutil -hashfile Remember_Setup_10.713.exe SHA256`. Compare the resulting 64-character value with the SHA-256 above.

**RU:** Ничего устанавливать не нужно: `certutil` и PowerShell встроены в Windows. Откройте папку со скачанным файлом, введите `cmd` в адресной строке Проводника и нажмите Enter, затем выполните `certutil -hashfile Remember_Setup_10.713.exe SHA256`. Сравните полученное 64-символьное значение с SHA-256 выше.

---

## 🧩 Вихідний код, документація та ліцензія / Source code and license

**UA:** Вихідний код **версії 10.710**, розміщений у цьому репозиторії, відкритий і розповсюджується за ліцензією [MIT](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/LICENSE). Він призначений лише для збирання та вивчення версії 10.710; вихідний код версії 10.713 не публікується. Перед використанням програми для розрахунку зарплати, податків чи інших фінансових розрахунків прочитайте [застереження](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/DISCLAIMER.md): програма надається без гарантій, а ставки та параметри змінюються з часом, тому їх потрібно звіряти з чинним законодавством.

**EN:** The **version 10.710** source code in this repository is open and released under the [MIT License](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/LICENSE). It is provided only for building and studying version 10.710; the source code of version 10.713 is not published. Please read the [disclaimer](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/DISCLAIMER.md) before using the program for payroll, tax or other financial calculations: it is provided without any warranty, and rates and parameters change over time.

**RU:** Исходный код **версии 10.710**, размещённый в этом репозитории, открыт и распространяется по лицензии [MIT](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/LICENSE). Он предназначен только для сборки и изучения версии 10.710; исходный код версии 10.713 не публикуется. Перед использованием программы для расчёта зарплаты, налогов или других финансовых расчётов прочитайте [предупреждение](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/DISCLAIMER.md): программа предоставляется без гарантий, а ставки и параметры со временем меняются, поэтому их нужно сверять с действующим законодательством.

| Що / What | Де / Where |
| :--- | :--- |
| Про автора та проєкт / About the author (UA · EN · RU) | [README_AUTHOR.md](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/README_AUTHOR.md) |
| Збирання з вихідного коду (v10.710) / Build instructions (v10.710) | [README_BUILD.md](https://github.com/tehnaglad-assm/Remember-me-ERP/blob/main/README_BUILD.md) |
| Вихідний код з коментарями (v10.710) / Commented source code (v10.710) | [Source_Commented](https://github.com/tehnaglad-assm/Remember-me-ERP/tree/main/Source_Commented) |
| Вихідний код для збирання (v10.710) / Source code for building (v10.710) | [Source_Build](https://github.com/tehnaglad-assm/Remember-me-ERP/tree/main/Source_Build) |
| Об'єктні файли, шаблони, довідка (v10.710) / Object files, templates, help (v10.710) | [Obj_Res](https://github.com/tehnaglad-assm/Remember-me-ERP/tree/main/Obj_Res) |
| Каталог даних і БД, v10.710 / Data catalog, v10.710 (EN) | [Remember_me_Data_Catalog_v10.710_en.docx](https://github.com/tehnaglad-assm/Remember-me-ERP/raw/main/Remember_me_Data_Catalog_v10.710_en.docx) |
| Каталог даних і БД, v10.710 / Data catalog, v10.710 (RU) | [Remember_me_Data_Catalog_v10.710_ru.docx](https://github.com/tehnaglad-assm/Remember-me-ERP/raw/main/Remember_me_Data_Catalog_v10.710_ru.docx) |

---

## 📊 Порівняння можливостей: Remember me vs 1С:Бухгалтерія / BAS

Це програми різних класів: **1С / BAS** закриває регламентований бухгалтерський та податковий облік із планом рахунків і проводками, тоді як **Remember me (v10.713)** створена для швидкої щоденної операційної роботи (замовлення, склад, зарплата, діловодство) без складного впровадження та витрат на сервери.

| Напрям | 1С:Бухгалтерія / BAS | Remember me (v10.713) |
| :--- | :--- | :--- |
| **Призначення** | Універсальний бухгалтерський та податковий облік | Операційний облік за ланцюжком «заявка → КП → рахунок → відвантаження» |
| **Модель та архітектура БД** | План рахунків, подвійний запис, проводки, важка СУБД | Власна бінарна БД в одному файлі (схема v38) з контрольними сумами та `.bak` |
| **Мережева робота (Клієнт-Сервер)** | Потрібен виділений сервер, СУБД та системний адміністратор | **До 100 ПК у мережі (1 майстер + 99 клієнтів)** через спільну папку (Google Диск, OneDrive, Syncthing, LAN) із шифруванням AES |
| **Продажі, ТТН та склад** | Реалізація, рахунки, облік за партіями та методами оцінки | Повний цикл документів, окремий модуль ТТН (16 полів), складські залишки, списання матеріалів під замовлення |
| **Табель і зарплата** | Повний кадровий облік потребує окремих конфігурацій | Вбудований табель (штатні та наймані працівники, надурочні, проїзд), автоматичний розрахунок ЄСВ, ПДФО, ВЗ та відомості |
| **Діловодство та документи** | Не є основною функцією | Доручення, накази, листи, єдиний архів підприємства, контроль виконання, каскадний миттєвий пошук |
| **Друк та шаблони** | Типові друковані форми (налаштування через конфігуратор) | Гнучкі HTML-шаблони у папці `Draft` (легко редагуються самостійно, відкриваються в Excel/Word) та копія кожного документа у форматі Word (.doc) |
| **Звітність та банк** | Декларації, ЄРПН, клієнт-банк, автооновлення законодавства | Немає (програма готує дані для бухгалтера; ставки податків коригуються вручну) |
| **Встановлення та розмір** | Складне встановлення, дистрибутив займає гігабайти | Чистий асемблер: інсталятор ~2.8 МБ (після встановлення ~8.11 МБ), **програма не використовує реєстр Windows (установник створює лише запис для видалення)** |
| **Вартість** | Платні ліцензії, підписка ІТС та послуги впровадження | **Повністю безкоштовно** |

---

## ❓ Часті запитання (FAQ) — Українською

**1. Чи може Remember me повністю замінити 1С / BAS?**
Ні, якщо вам потрібні план рахунків, бухгалтерські проводки, баланс, клієнт-банк або подання податкових декларацій. Програма створена для власників бізнесу, менеджерів, комірників і керівників виробництва, щоб вести управлінський облік, замовлення, склад і зарплату без витрат на ліцензії та обслуговування.

**2. Скільки комп'ютерів можуть одночасно працювати з однією базою?**
У режимі «Клієнт-Сервер» підтримується робота **до 100 робочих місць одночасно** (1 головний ПК-майстер та до 99 клієнтських ПК). Обмін змінами відбувається пакетно за розкладом або вручну через будь-яку спільну папку (локальна мережа або хмарні диски) без купівлі виділеного сервера.

**3. Як захищені дані при синхронізації через хмару?**
Усі пакети обміну між майстром і клієнтами шифруються алгоритмом **AES** із загальним паролем та перевіряються контрольними сумами. Кожні 15 хвилин програма робить автозбереження і створює резервну копію `.bak`, а вбудоване вікно конфліктів захищає базу від дублів рахунків або списання товару в мінус.

**4. Чи потрібні спеціальні знання для запуску та налаштування?**
Ні. Програма встановлюється за кілька секунд, не використовує реєстр Windows (інсталятор створює лише запис для видалення) і містить вбудовану довідку (`F1`) трьома мовами (UA / RU / EN) з покроковою інструкцією налаштування мережевої роботи.

**5. Чи можна отримати документи у форматі Word?**
Так. Починаючи з версії 10.713 кожен документ (рахунок, акт, лист, наказ, накладна, ТТН тощо) можна одночасно зберігати у форматі Word (.doc). Прапорець знаходиться в «Налаштуваннях програми» й за замовчуванням увімкнений.

**6. Чи доступний вихідний код версії 10.713?**
Ні. У репозиторії розміщено вихідний код версії 10.710 — лише для збирання та вивчення цієї версії. Актуальна версія 10.713 розповсюджується у вигляді інсталятора в розділі Releases.

---

## ❓ Frequently Asked Questions (FAQ) — English

**1. Can Remember me fully replace 1C / BAS?**
No, if you need a chart of accounts, accounting entries, a balance sheet, online banking or tax return filing. The program is built for business owners, managers, storekeepers and production heads to keep management accounting, orders, stock and payroll without licence and maintenance costs.

**2. How many computers can work with one database at the same time?**
In Client-Server mode up to **100 workstations** are supported at once (1 master PC and up to 99 client PCs). Changes are exchanged in packets, on a schedule or manually, through any shared folder (local network or cloud drives), with no dedicated server to buy.

**3. How is data protected when syncing through the cloud?**
All exchange packets between the master and the clients are encrypted with **AES** using a shared password and verified with checksums. Every 15 minutes the program autosaves and makes a `.bak` backup, and the built-in conflict window protects the database from duplicate invoices or stock going negative.

**4. Do I need special knowledge to install and set it up?**
No. The program installs in a few seconds, does not use the Windows registry (the installer only creates an uninstall entry) and includes built-in help (`F1`) in three languages (UA / RU / EN) with step-by-step instructions for network setup.

**5. Can I get documents in Word format?**
Yes. Starting with version 10.713 every document (invoice, act, letter, order, delivery note, TTN, etc.) can be saved in Word (.doc) format at the same time. The checkbox is in Program Settings and is on by default.

**6. Is the source code of version 10.713 available?**
No. The repository contains the source code of version 10.710 only, for building and studying that version. The current version 10.713 is distributed as an installer in the Releases section.

