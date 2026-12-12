# Building Remember me

**English** · [Українська](#українська) · [Русский](#русский)

---

## English

### Building Remember me

This document explains how to build the executable of *Remember me* from its
source code, what each folder of the repository contains, and which tools are
needed.

#### Repository layout

```
Remember_me/
├── Source_Commented/
├── Source_Build/
└── Obj_Res/
```

| Folder | Contents | Use it to |
|---|---|---|
| [`Source_Commented/`](Source_Commented/) | The source code with comments and explanations | study the code |
| [`Source_Build/`](Source_Build/) | The same source code without comments, plus the resource script and the icon it refers to | build the program from source |
| [`Obj_Res/`](Obj_Res/) | Ready-made object files and the compiled resource | link the program without compiling |

The two source folders contain the same program code: one set of files with
comments, one without. There are three ways to use the repository:

1. **Study the code** — read the files in `Source_Commented/`.
2. **Build from source** — use `Source_Build/` and the tools listed below.
3. **Link without compiling** — use `Obj_Res/` with the linker only (see
   "Linking without compiling" below).

#### Tools used to build Remember me

The tools below are **not part of this repository** and are not covered by its
license. Obtain them from their publishers.

##### 1. Assembler — JWasm v2.21

**JWasm v2.21** was used to assemble the source code and generate object files.
JWasm is an open-source MASM-compatible assembler; its project page is
<https://github.com/JWasm/JWasm>.

**Why JWasm was chosen:**

Originally, the main program module was assembled using the TASM32 assembler.
However, as the module grew, it eventually reached the 65,536-line limit imposed
by TASM32. At that point, I decided to switch to JWasm, which does not have this
particular limitation. This made it possible to continue developing and
integrating the main program module without being constrained by the previous
line-count limit.

##### 2. Linker — TLINK32

**TLINK32**, from the Borland International toolset, was used to link the object
files and produce the executable.

Tool version:

`Turbo Link Version 1.6.71.0`  
`Copyright (c) 1993, 1996 Borland International`

Embarcadero's free C++ compiler package
(<https://www.embarcadero.com/free-tools/ccompiler>) lists a Turbo Incremental
Linker (`tlink32`) and the `implib` utility among its tools. I have not checked
whether the version in that package is the same as the one I used.

##### 3. Resource Compiler — BRCC32

**BRCC32**, from the same Borland International toolset, was used to compile the
resource file. Its purpose in this project was to include the application icon
in the executable. A ready-made compiled resource is provided in `Obj_Res/`, so
BRCC32 is only needed if you change the resource script or the icon.

##### Summary

| Build stage | Tool |
|---|---|
| Assembly and object file generation | JWasm v2.21 |
| Resource compilation | BRCC32 |
| Linking | TLINK32 v1.6.71.0 |

#### Building from source

Put the contents of `Source_Build/` into one folder, together with the import
libraries (see "Import libraries" below), then run the following commands in
this order.

**1. Assemble the three database modules:**

```
jwasm -q -e500 -Cp -zt0 -omf -FoRdbCore.obj RdbCore.asm
jwasm -q -e500 -Cp -zt0 -omf -FoRdbSchema.obj RdbSchema.asm
jwasm -q -e500 -Cp -zt0 -omf -FoRdbData.obj RdbData.asm
```

**2. Assemble the main module:**

```
JWasm.exe -q -e500 -Cp -zt0 -omf -FoRemember.obj Remember.asm
```

**3. Compile the resource (the application icon):**

```
brcc32 Remember.rc
```

**4. Link the executable:**

```
tlink32 /Tpe /aa /c /x Remember.obj RdbCore.obj RdbSchema.obj RdbData.obj,,,import32.lib comctl32.lib gdi32.lib user32.lib kernel32.lib shell32.lib,,Remember.res
```

The result is `Remember.exe`, a 32-bit Windows program.

A short explanation of the options: for JWasm, `-q` suppresses the banner,
`-e500` raises the error limit, `-Cp` preserves the case of identifiers, `-zt0`
turns off the decoration of stdcall names, `-omf` produces OMF object files
(the format TLINK32 reads), and `-Fo` sets the name of the object file. For
TLINK32, `/Tpe` creates a 32-bit Windows executable, `/aa` marks it as a
Windows GUI application, `/c` makes symbol names case-sensitive, and `/x`
suppresses the map file. The positions between the commas are: object files,
executable name (default), map file (none), libraries, definition file (none),
and resource file.

#### Import libraries

The link command uses six import libraries. They are **not included** in this
repository.

- `import32.lib` is part of the Borland toolset and is installed together with
  the Borland tools.
- `comctl32.lib`, `gdi32.lib`, `user32.lib`, `kernel32.lib` and `shell32.lib`
  are import libraries of the corresponding Windows system DLLs. They can be
  created with the `implib` utility from the **32-bit** versions of these DLLs
  (on 64-bit Windows the 32-bit DLLs are in the `SysWOW64` folder of the Windows
  directory), for example:

```
implib kernel32.lib kernel32.dll
```

Place the libraries in the build folder, or point the linker to their folder
with the `/L` option.

#### Important: assemble the main module without comments

The main module must be assembled from the **clean** version (`Source_Build/`),
which has no comments.

JWasm has a limitation defined by the `MAX_LINE_LEN` parameter: the maximum
length of a single physical source line is **600 bytes**. Some lines of the
commented version are longer than that, and the assembler stops with an error.

For this reason, I provide two versions of the source files:

- **Commented source files** (`Source_Commented/`) — containing the original
  comments, explanations, and notes. They are intended for studying the program,
  understanding its algorithms, internal logic, and implementation details.
- **Clean source files** (`Source_Build/`) — with comments removed, specifically
  prepared for compilation with JWasm.

Both versions contain the same program code. The clean files were made from the
commented ones by removing the comments; the only other difference is that a few
very long `db` lines (mostly built-in texts) are split into several consecutive
lines of at most 300 characters. The commented versions are provided for
reference and educational purposes, while the clean versions are used to build
the executable.

The three database modules have short lines and assemble correctly in either
version.

#### Important: the padding block `ZakSwapRowsPad`

Just before the entry point `start` in the main module there is a block of 5840
`NOP` bytes:

```
ZakSwapRowsPad db 5840 dup(90h)
```

**Do not remove it.** The block is never executed: the program starts at the
label `start`, which comes after it. It exists to work around a defect in the
object files that JWasm writes, which I reproduced with the official JWasm
sources.

JWasm writes the table of public names (the `PUBDEF` records) twice: first
provisionally, and then again, over the same place in the file, with the final
offsets. It silently assumes that both versions occupy exactly the same number
of bytes. If the offset of some procedure lies right at the 64 KB boundary
(`10000h`), the size of the offset field in its record changes between the two
passes (2 bytes up to `0FFFFh`, 4 bytes above it). The final table then becomes
a few bytes longer or shorter than the first one and overwrites the beginning of
the next section of the file. The object file is corrupted, and TLINK32 stops
with an error such as:

```
Fatal: Bad object file ... near file offset ...
```

The padding block shifts all procedures so that no public name lies close to
the `10000h` boundary: the size of the block is chosen so that the nearest
public names are at least 600 bytes away from it on each side.

**If you change the code of the main module** and the link fails with this
error, the size of the block has to be chosen again:

1. take the list of the offsets of the public names of the main object file;
2. try other sizes of the block until no public name falls within about 600
   bytes of the `10000h` boundary;
3. change the number in `db 5840 dup(90h)` and assemble again.

#### Linking without compiling

If you only want to produce the executable from the ready-made files, you do not
need JWasm or BRCC32. Copy the contents of `Obj_Res/` into one folder together
with the import libraries (see above) and run the linker command from step 4:

```
tlink32 /Tpe /aa /c /x Remember.obj RdbCore.obj RdbSchema.obj RdbData.obj,,,import32.lib comctl32.lib gdi32.lib user32.lib kernel32.lib shell32.lib,,Remember.res
```

#### Licensing of tools and libraries

The source code of *Remember me* is published under the [MIT License](LICENSE).
The tools described above and the import libraries are **not part of that
source code and are not covered by the MIT License**; they remain the property
of their respective owners and are subject to their own terms.

---

## Українська

### Збирання Remember me

У цьому документі пояснюється, як зібрати виконуваний файл *Remember me* з
вихідного коду, що містить кожна папка репозиторію і які інструменти потрібні.

#### Структура репозиторію

```
Remember_me/
├── Source_Commented/
├── Source_Build/
└── Obj_Res/
```

| Папка | Вміст | Для чого використовувати |
|---|---|---|
| [`Source_Commented/`](Source_Commented/) | Вихідний код із коментарями та поясненнями | вивчення коду |
| [`Source_Build/`](Source_Build/) | Той самий вихідний код без коментарів, а також скрипт ресурсів і значок, на який він посилається | збирання програми з вихідного коду |
| [`Obj_Res/`](Obj_Res/) | Готові об'єктні файли та скомпільований ресурс | компонування програми без компіляції |

Обидві папки з вихідним кодом містять той самий програмний код: один набір
файлів із коментарями, інший — без них. Репозиторієм можна користуватися трьома
способами:

1. **Вивчати код** — читати файли в `Source_Commented/`.
2. **Зібрати з вихідного коду** — використати `Source_Build/` та інструменти,
   наведені нижче.
3. **Скомпонувати без компіляції** — використати `Obj_Res/` лише з лінкером
   (див. «Компонування без компіляції» нижче).

#### Інструменти, використані для збирання Remember me

Наведені нижче інструменти **не входять до цього репозиторію** і не охоплюються
його ліцензією. Отримуйте їх у їхніх видавців.

##### 1. Асемблер — JWasm v2.21

Для асемблювання вихідного коду та створення об'єктних файлів використано
**JWasm v2.21**. JWasm — це асемблер із відкритим кодом, сумісний із MASM;
сторінка проєкту: <https://github.com/JWasm/JWasm>.

**Чому обрано JWasm:**

Спочатку головний модуль програми асемблювався за допомогою TASM32. Проте в
міру зростання модуля він досяг ліміту в 65 536 рядків, який накладає TASM32.
Тоді я вирішив перейти на JWasm, у якого такого обмеження немає. Це дало змогу
й далі розвивати та інтегрувати головний модуль, не обмежуючись попереднім
лімітом кількості рядків.

##### 2. Лінкер — TLINK32

Для компонування об'єктних файлів і створення виконуваного файлу використано
**TLINK32** з інструментарію Borland International.

Версія інструмента:

`Turbo Link Version 1.6.71.0`  
`Copyright (c) 1993, 1996 Borland International`

Безкоштовний пакет C++ компілятора Embarcadero
(<https://www.embarcadero.com/free-tools/ccompiler>) має серед своїх
інструментів Turbo Incremental Linker (`tlink32`) та утиліту `implib`. Я не
перевіряв, чи збігається версія з цього пакета з тією, якою користувався я.

##### 3. Компілятор ресурсів — BRCC32

Для компіляції файлу ресурсів використано **BRCC32** з того самого
інструментарію Borland International. У цьому проєкті він потрібен, щоб
вбудувати у виконуваний файл значок застосунку. Готовий скомпільований ресурс
лежить у `Obj_Res/`, тож BRCC32 потрібен лише тоді, коли ви змінюєте скрипт
ресурсів або значок.

##### Підсумок

| Етап збирання | Інструмент |
|---|---|
| Асемблювання та створення об'єктних файлів | JWasm v2.21 |
| Компіляція ресурсів | BRCC32 |
| Компонування | TLINK32 v1.6.71.0 |

#### Збирання з вихідного коду

Покладіть вміст `Source_Build/` в одну папку разом із бібліотеками імпорту
(див. «Бібліотеки імпорту» нижче) і виконайте наведені команди в такому
порядку.

**1. Асемблюйте три модулі бази даних:**

```
jwasm -q -e500 -Cp -zt0 -omf -FoRdbCore.obj RdbCore.asm
jwasm -q -e500 -Cp -zt0 -omf -FoRdbSchema.obj RdbSchema.asm
jwasm -q -e500 -Cp -zt0 -omf -FoRdbData.obj RdbData.asm
```

**2. Асемблюйте головний модуль:**

```
JWasm.exe -q -e500 -Cp -zt0 -omf -FoRemember.obj Remember.asm
```

**3. Скомпілюйте ресурс (значок застосунку):**

```
brcc32 Remember.rc
```

**4. Скомпонуйте виконуваний файл:**

```
tlink32 /Tpe /aa /c /x Remember.obj RdbCore.obj RdbSchema.obj RdbData.obj,,,import32.lib comctl32.lib gdi32.lib user32.lib kernel32.lib shell32.lib,,Remember.res
```

Результат — `Remember.exe`, 32-розрядна програма для Windows.

Коротко про параметри. Для JWasm: `-q` вимикає банер, `-e500` збільшує ліміт
помилок, `-Cp` зберігає регістр ідентифікаторів, `-zt0` вимикає декорування
імен stdcall, `-omf` створює об'єктні файли формату OMF (його читає TLINK32), а
`-Fo` задає ім'я об'єктного файлу. Для TLINK32: `/Tpe` створює 32-розрядний
виконуваний файл Windows, `/aa` позначає його як віконний (GUI) застосунок, `/c`
робить імена символів чутливими до регістру, а `/x` вимикає створення файлу
карти (map). Позиції між комами означають: об'єктні файли, ім'я виконуваного
файлу (за замовчуванням), файл карти (немає), бібліотеки, файл визначень
(немає) і файл ресурсів.

#### Бібліотеки імпорту

Команда компонування використовує шість бібліотек імпорту. Вони **не входять**
до цього репозиторію.

- `import32.lib` — частина інструментарію Borland, встановлюється разом з
  інструментами Borland.
- `comctl32.lib`, `gdi32.lib`, `user32.lib`, `kernel32.lib` і `shell32.lib` —
  бібліотеки імпорту відповідних системних DLL Windows. Їх можна створити
  утилітою `implib` з **32-розрядних** версій цих DLL (у 64-розрядній Windows
  32-розрядні DLL лежать у папці `SysWOW64` каталогу Windows), наприклад:

```
implib kernel32.lib kernel32.dll
```

Розмістіть бібліотеки в папці збирання або вкажіть лінкеру папку з ними за
допомогою параметра `/L`.

#### Важливо: головний модуль асемблюється без коментарів

Головний модуль потрібно асемблювати з **чистої** версії (`Source_Build/`), яка
не містить коментарів.

У JWasm є обмеження, що задається параметром `MAX_LINE_LEN`: максимальна довжина
одного фізичного рядка вихідного коду — **600 байтів**. Частина рядків у версії
з коментарями довша, і асемблер зупиняється з помилкою.

З цієї причини я надаю дві версії вихідних файлів:

- **Вихідні файли з коментарями** (`Source_Commented/`) — з оригінальними
  коментарями, поясненнями та примітками. Вони призначені для вивчення
  програми, розуміння її алгоритмів, внутрішньої логіки та деталей реалізації.
- **Чисті вихідні файли** (`Source_Build/`) — без коментарів, спеціально
  підготовлені для компіляції за допомогою JWasm.

Обидві версії містять той самий програмний код. Чисті файли створено з файлів
із коментарями шляхом видалення коментарів; єдина інша відмінність — кілька
дуже довгих рядків `db` (здебільшого вбудовані тексти) розбито на кілька
послідовних рядків завдовжки не більше 300 символів. Версії з коментарями
надаються для ознайомлення й навчання, а для збирання виконуваного файлу
використовуються чисті версії.

Три модулі бази даних мають короткі рядки й коректно асемблюються в будь-якій
версії.

#### Важливо: заповнювальний блок `ZakSwapRowsPad`

Безпосередньо перед точкою входу `start` у головному модулі розташовано блок
із 5840 байтів `NOP`:

```
ZakSwapRowsPad db 5840 dup(90h)
```

**Не видаляйте його.** Цей блок ніколи не виконується: програма стартує з мітки
`start`, яка йде після нього. Він потрібен, щоб обійти дефект в об'єктних
файлах, які створює JWasm; я відтворив його на офіційних вихідних кодах JWasm.

JWasm записує таблицю публічних імен (записи `PUBDEF`) двічі: спочатку
попередньо, а потім повторно, на те саме місце файлу, вже з остаточними
зміщеннями. Він мовчки припускає, що обидва варіанти займають рівно однакову
кількість байтів. Якщо зміщення якоїсь процедури припадає якраз на межу 64 КБ
(`10000h`), розмір поля зміщення в її записі між двома проходами змінюється
(2 байти до `0FFFFh`, 4 байти вище). Остаточна таблиця стає на кілька байтів
довшою або коротшою за першу й затирає початок наступної секції файлу. Об'єктний
файл пошкоджується, і TLINK32 зупиняється з помилкою на кшталт:

```
Fatal: Bad object file ... near file offset ...
```

Заповнювальний блок зсуває всі процедури так, щоб жодне публічне ім'я не
опинялося поблизу межі `10000h`: розмір блока підібрано таким чином, щоб
найближчі публічні імена відстояли від неї щонайменше на 600 байтів з кожного
боку.

**Якщо ви змінюєте код головного модуля** і компонування завершується цією
помилкою, розмір блока потрібно підібрати знову:

1. візьміть список зміщень публічних імен головного об'єктного файлу;
2. пробуйте інші розміри блока, доки жодне публічне ім'я не потрапляє ближче
   ніж приблизно на 600 байтів до межі `10000h`;
3. змініть число в `db 5840 dup(90h)` і асемблюйте знову.

#### Компонування без компіляції

Якщо ви хочете лише отримати виконуваний файл із готових файлів, JWasm і BRCC32
не потрібні. Скопіюйте вміст `Obj_Res/` в одну папку разом із бібліотеками
імпорту (див. вище) і виконайте команду лінкера з кроку 4:

```
tlink32 /Tpe /aa /c /x Remember.obj RdbCore.obj RdbSchema.obj RdbData.obj,,,import32.lib comctl32.lib gdi32.lib user32.lib kernel32.lib shell32.lib,,Remember.res
```

#### Ліцензування інструментів і бібліотек

Вихідний код *Remember me* опубліковано на умовах [ліцензії MIT](LICENSE).
Описані вище інструменти та бібліотеки імпорту **не входять до складу цього
вихідного коду і не охоплюються ліцензією MIT**; вони залишаються власністю
своїх правовласників і підпадають під їхні власні умови.

---

## Русский

### Сборка Remember me

В этом документе объясняется, как собрать исполняемый файл *Remember me* из
исходного кода, что содержит каждая папка репозитория и какие инструменты
нужны.

#### Структура репозитория

```
Remember_me/
├── Source_Commented/
├── Source_Build/
└── Obj_Res/
```

| Папка | Содержимое | Для чего использовать |
|---|---|---|
| [`Source_Commented/`](Source_Commented/) | Исходный код с комментариями и пояснениями | изучение кода |
| [`Source_Build/`](Source_Build/) | Тот же исходный код без комментариев, а также скрипт ресурсов и значок, на который он ссылается | сборка программы из исходного кода |
| [`Obj_Res/`](Obj_Res/) | Готовые объектные файлы и скомпилированный ресурс | компоновка программы без компиляции |

Обе папки с исходным кодом содержат один и тот же программный код: один набор
файлов с комментариями, другой — без них. Репозиторием можно пользоваться тремя
способами:

1. **Изучать код** — читать файлы в `Source_Commented/`.
2. **Собрать из исходного кода** — использовать `Source_Build/` и инструменты,
   перечисленные ниже.
3. **Скомпоновать без компиляции** — использовать `Obj_Res/` только с
   компоновщиком (см. «Компоновка без компиляции» ниже).

#### Инструменты, использованные для сборки Remember me

Перечисленные ниже инструменты **не входят в этот репозиторий** и не
охватываются его лицензией. Получайте их у их издателей.

##### 1. Ассемблер — JWasm v2.21

Для ассемблирования исходного кода и создания объектных файлов использовался
**JWasm v2.21**. JWasm — это ассемблер с открытым исходным кодом, совместимый с
MASM; страница проекта: <https://github.com/JWasm/JWasm>.

**Почему выбран JWasm:**

Сначала главный модуль программы ассемблировался с помощью TASM32. Однако по
мере роста модуля он достиг лимита в 65 536 строк, который накладывает TASM32.
Тогда я решил перейти на JWasm, у которого такого ограничения нет. Это
позволило и дальше развивать и интегрировать главный модуль, не ограничиваясь
прежним лимитом количества строк.

##### 2. Компоновщик — TLINK32

Для компоновки объектных файлов и создания исполняемого файла использовался
**TLINK32** из инструментария Borland International.

Версия инструмента:

`Turbo Link Version 1.6.71.0`  
`Copyright (c) 1993, 1996 Borland International`

Бесплатный пакет C++ компилятора Embarcadero
(<https://www.embarcadero.com/free-tools/ccompiler>) указывает среди своих
инструментов Turbo Incremental Linker (`tlink32`) и утилиту `implib`. Я не
проверял, совпадает ли версия из этого пакета с той, которой пользовался я.

##### 3. Компилятор ресурсов — BRCC32

Для компиляции файла ресурсов использовался **BRCC32** из того же
инструментария Borland International. В этом проекте он нужен, чтобы встроить в
исполняемый файл значок приложения. Готовый скомпилированный ресурс лежит в
`Obj_Res/`, так что BRCC32 нужен только в том случае, если вы меняете скрипт
ресурсов или значок.

##### Итог

| Этап сборки | Инструмент |
|---|---|
| Ассемблирование и создание объектных файлов | JWasm v2.21 |
| Компиляция ресурсов | BRCC32 |
| Компоновка | TLINK32 v1.6.71.0 |

#### Сборка из исходного кода

Положите содержимое `Source_Build/` в одну папку вместе с библиотеками импорта
(см. «Библиотеки импорта» ниже) и выполните приведённые команды в таком
порядке.

**1. Ассемблируйте три модуля базы данных:**

```
jwasm -q -e500 -Cp -zt0 -omf -FoRdbCore.obj RdbCore.asm
jwasm -q -e500 -Cp -zt0 -omf -FoRdbSchema.obj RdbSchema.asm
jwasm -q -e500 -Cp -zt0 -omf -FoRdbData.obj RdbData.asm
```

**2. Ассемблируйте главный модуль:**

```
JWasm.exe -q -e500 -Cp -zt0 -omf -FoRemember.obj Remember.asm
```

**3. Скомпилируйте ресурс (значок приложения):**

```
brcc32 Remember.rc
```

**4. Скомпонуйте исполняемый файл:**

```
tlink32 /Tpe /aa /c /x Remember.obj RdbCore.obj RdbSchema.obj RdbData.obj,,,import32.lib comctl32.lib gdi32.lib user32.lib kernel32.lib shell32.lib,,Remember.res
```

Результат — `Remember.exe`, 32-разрядная программа для Windows.

Кратко о параметрах. Для JWasm: `-q` отключает баннер, `-e500` увеличивает лимит
ошибок, `-Cp` сохраняет регистр идентификаторов, `-zt0` отключает декорирование
имён stdcall, `-omf` создаёт объектные файлы формата OMF (его читает TLINK32), а
`-Fo` задаёт имя объектного файла. Для TLINK32: `/Tpe` создаёт 32-разрядный
исполняемый файл Windows, `/aa` помечает его как оконное (GUI) приложение, `/c`
делает имена символов чувствительными к регистру, а `/x` отключает создание
файла карты (map). Позиции между запятыми означают: объектные файлы, имя
исполняемого файла (по умолчанию), файл карты (нет), библиотеки, файл
определений (нет) и файл ресурсов.

#### Библиотеки импорта

Команда компоновки использует шесть библиотек импорта. Они **не входят** в этот
репозиторий.

- `import32.lib` — часть инструментария Borland, устанавливается вместе с
  инструментами Borland.
- `comctl32.lib`, `gdi32.lib`, `user32.lib`, `kernel32.lib` и `shell32.lib` —
  библиотеки импорта соответствующих системных DLL Windows. Их можно создать
  утилитой `implib` из **32-разрядных** версий этих DLL (в 64-разрядной Windows
  32-разрядные DLL лежат в папке `SysWOW64` каталога Windows), например:

```
implib kernel32.lib kernel32.dll
```

Разместите библиотеки в папке сборки или укажите компоновщику папку с ними с
помощью параметра `/L`.

#### Важно: главный модуль ассемблируется без комментариев

Главный модуль нужно ассемблировать из **чистой** версии (`Source_Build/`), в
которой нет комментариев.

У JWasm есть ограничение, задаваемое параметром `MAX_LINE_LEN`: максимальная
длина одной физической строки исходного кода — **600 байт**. Часть строк в
версии с комментариями длиннее, и ассемблер останавливается с ошибкой.

По этой причине я предоставляю две версии исходных файлов:

- **Исходные файлы с комментариями** (`Source_Commented/`) — с оригинальными
  комментариями, пояснениями и заметками. Они предназначены для изучения
  программы, понимания её алгоритмов, внутренней логики и деталей реализации.
- **Чистые исходные файлы** (`Source_Build/`) — без комментариев, специально
  подготовленные для компиляции с помощью JWasm.

Обе версии содержат один и тот же программный код. Чистые файлы получены из
файлов с комментариями удалением комментариев; единственное другое отличие —
несколько очень длинных строк `db` (в основном встроенные тексты) разбиты на
несколько последовательных строк длиной не более 300 символов. Версии с
комментариями предоставляются для ознакомления и обучения, а для сборки
исполняемого файла используются чистые версии.

Три модуля базы данных имеют короткие строки и корректно ассемблируются в любой
версии.

#### Важно: заполняющий блок `ZakSwapRowsPad`

Непосредственно перед точкой входа `start` в главном модуле расположен блок из
5840 байт `NOP`:

```
ZakSwapRowsPad db 5840 dup(90h)
```

**Не удаляйте его.** Этот блок никогда не выполняется: программа стартует с
метки `start`, которая идёт после него. Он нужен, чтобы обойти дефект в
объектных файлах, которые создаёт JWasm; я воспроизвёл его на официальных
исходниках JWasm.

JWasm записывает таблицу публичных имён (записи `PUBDEF`) дважды: сначала
предварительно, а затем повторно, на то же место файла, уже с окончательными
смещениями. Он молча предполагает, что оба варианта занимают ровно одинаковое
количество байт. Если смещение какой-либо процедуры приходится как раз на
границу 64 КБ (`10000h`), размер поля смещения в её записи между двумя
проходами меняется (2 байта до `0FFFFh`, 4 байта выше). Окончательная таблица
становится на несколько байт длиннее или короче первой и затирает начало
следующей секции файла. Объектный файл повреждается, и TLINK32 останавливается
с ошибкой вроде:

```
Fatal: Bad object file ... near file offset ...
```

Заполняющий блок сдвигает все процедуры так, чтобы ни одно публичное имя не
оказывалось вблизи границы `10000h`: размер блока подобран так, чтобы ближайшие
публичные имена отстояли от неё не менее чем на 600 байт с каждой стороны.

**Если вы меняете код главного модуля** и компоновка завершается этой ошибкой,
размер блока нужно подобрать заново:

1. возьмите список смещений публичных имён главного объектного файла;
2. пробуйте другие размеры блока, пока ни одно публичное имя не окажется ближе
   чем примерно на 600 байт к границе `10000h`;
3. измените число в `db 5840 dup(90h)` и ассемблируйте снова.

#### Компоновка без компиляции

Если вы хотите только получить исполняемый файл из готовых файлов, JWasm и
BRCC32 не нужны. Скопируйте содержимое `Obj_Res/` в одну папку вместе с
библиотеками импорта (см. выше) и выполните команду компоновщика из шага 4:

```
tlink32 /Tpe /aa /c /x Remember.obj RdbCore.obj RdbSchema.obj RdbData.obj,,,import32.lib comctl32.lib gdi32.lib user32.lib kernel32.lib shell32.lib,,Remember.res
```

#### Лицензирование инструментов и библиотек

Исходный код *Remember me* опубликован на условиях [лицензии MIT](LICENSE).
Описанные выше инструменты и библиотеки импорта **не входят в состав этого
исходного кода и не охватываются лицензией MIT**; они остаются собственностью
своих правообладателей и подпадают под их собственные условия.
