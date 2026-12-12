# Remember me

**English** · [Українська](#українська) · [Русский](#русский)

---

## English

### The Story Behind the Project

#### A Word from the Author

**Author:** Andrey Ryshkov\
**Mykolaiv, Ukraine**

---

#### Where it began

The idea behind *Remember me* emerged around 2016, when I was working as a
manager at a small manufacturing and metalworking company.

My responsibilities covered a wide range of business processes: finances,
primary documents, contracts, incoming orders, production and shipment,
procurement, financial analysis, correspondence, and much more. I was trying
to keep all this information under control using numerous Excel spreadsheets
and folders. It worked, but it was a kind of manageable chaos: the information
was scattered, and keeping the whole picture in mind required constant effort.

I began thinking about a compact tool that could bring these processes together
in one place — a practical working environment for the people who actually run
a small business.

#### The first attempt

In 2018, the company's owner hired an external team of programmers to develop a
web application based on these ideas. I supervised the work and took an active
part in shaping the product.

In about six months, we managed to build a rather interesting product.
Unfortunately, the owner stopped financing the project when it reached the
testing stage. The application was never brought into regular use, but the
ideas, accumulated experience, and groundwork from that project became an
important foundation for *Remember me*.

#### Why assembler

I have been interested in assembler programming since 1998, beginning back in
the DOS era with the Intel 8086 processor.

I did try other languages, C and C++ among them, but I never managed to leave
assembler behind. It gives me a sense of direct control and freedom. When I
write in assembler, I feel as though I begin to think like a machine — to
understand its logic from the inside and become part of the process.

That is why *Remember me* was written entirely in pure assembler. This was a
conscious choice, consistent with the way I have approached programming
throughout my life.

#### Building Remember me

Over the years, I developed individual modules and gradually shaped the ideas
behind the application. I worked independently, without external funding, rigid
deadlines, or customer-imposed requirements.

The process of bringing these independently developed modules together into a
single, fully integrated application began in the summer of 2026. This work
resulted in *Remember me*, version 10.710 — the complete application as it
exists today.

The application is intended for owners and managers of small companies,
supervisors, and purchasing staff. It brings together everyday operational
tasks such as:

- applications, quotations, and invoices;
- deliveries and order fulfilment;
- purchasing and warehouse operations;
- payroll calculations;
- document workflow;
- preparation of data for the accountant;
- management information and analytics.

*Remember me* is not intended to replace accounting software. Its purpose is to
organise the operational and managerial information that surrounds a company's
day-to-day work and to make that information easier to manage.

I wanted the program to remain compact while offering substantial functional
and computational capabilities. I cared more about practical usefulness and the
ability to handle real work than about creating a large, universal product with
an unnecessarily broad interface.

#### The role of AI assistance

*Remember me* was built in close collaboration with an AI assistant, Claude,
developed by Anthropic. I want to describe that collaboration plainly.

The concept, the architecture, the functionality, and every decision about how
the program should work are mine. I wrote the specifications, set the
requirements, tested each version, reported the bugs, and decided what was
accepted and what was not.

A significant part of the code was written and debugged in dialogue with
Claude. I would describe the task and the expected behaviour, Claude proposed
and wrote the implementation, and I checked it against real work and sent it
back for correction until it behaved as intended. Claude also helped find many
non-obvious errors, supported an interactive debugging process that often
reminded me of working with SoftICE, and suggested technical approaches to
difficult problems. The English version of the source comments was also
prepared with Claude's help.

I consider this a fair and honest description of how the project was made, and
I think Claude's contribution deserves to be acknowledged openly. The project
as a whole, including its direction, its defects, and the responsibility for
publishing it, remains mine.

#### More than a program

I am 51 years old, and *Remember me* is the most complex and ambitious software
project I have created. In many ways, I see it as the culmination of my
programming journey.

Over the years, my professional experience, habits of analysis, and approach to
organising business processes have become part of the program. I sometimes
think of it as having cloned a part of myself into software: a portion of my
thinking, experience, and way of approaching work has been turned into a
digital tool.

That is also where the name *Remember me* comes from. It is not just a product
name. It expresses something personal.

I am preparing to hand the program over to my company for further use, and I
want to make its source code publicly available. My goal is not simply to
attract users or achieve commercial success. I want the project to remain
accessible, understandable, and capable of continuing to exist even when I am
no longer able to maintain it.

I believe that a person continues to live, in a certain sense, as long as they
are remembered. Perhaps *Remember me* is my way of leaving behind something
tangible — not only a collection of source files, but also a record of how I
thought, worked, and tried to solve problems.

#### About the source code

*Remember me* is the final name of the product. Some internal identifiers and
names in the source code use the working name *Window_tabs* (for example the
"Window_tabs DB" storage module); it is the same program.

The source code is published in two forms that contain **the same program
code**:

- [`Source_Commented/`](Source_Commented/) — the source with comments, intended
  for studying the program. The comments explain the structure of the code and
  the reasoning behind particular sections, and the header of each module
  describes what it does and how it is built. I hope this will make the project
  easier to understand for another programmer, even if that programmer has
  never met me.
- [`Source_Build/`](Source_Build/) — the same code with the comments removed,
  used to build the executable (the assembler I use limits the length of a
  source line, so the commented main module cannot be assembled as it is).

Ready-made object files are provided in [`Obj_Res/`](Obj_Res/). Build
instructions, the list of tools and the reasons for these choices are in
[README_BUILD.md](README_BUILD.md).

#### License and important notice

The source code is published under the terms of the [MIT License](LICENSE) (the
license text is in English), so that anyone interested can examine it, learn
from it, use it, or continue developing the project in the future.

Please read [DISCLAIMER.md](DISCLAIMER.md) before using the program for payroll,
tax, or financial calculations. The program is provided without any warranty,
and the rates and parameters it works with (such as social contributions,
income tax, the military levy, the minimum wage, and the subsistence minimum)
change over time. They must always be verified against the legislation in force,
and the results should be checked by a qualified accountant.

#### A final word

*Remember me* was created to solve practical problems, but it has become much
more than a tool for managing a small business. It is the result of many years
of experience, persistence, curiosity, and a personal commitment to assembler
programming.

**If this program or its source code remains useful to someone in the future,
then the work will not have been in vain.**

---

*Remember me — Version 10.710 (2026)*\
*Created by Andrey Ryshkov*\
*Mykolaiv, Ukraine*

---

## Українська

### Історія проєкту

#### Слово від автора

**Автор:** Андрій Ришков\
**Миколаїв, Україна**

---

#### З чого все почалося

Ідея *Remember me* виникла приблизно у 2016 році, коли я працював менеджером на
невеликому підприємстві, що займалося виробництвом і металообробкою.

Мої обов'язки охоплювали широке коло бізнес-процесів: фінанси, первинні
документи, договори, вхідні замовлення, виробництво й відвантаження, закупівлі,
фінансовий аналіз, листування та багато іншого. Я намагався тримати всю цю
інформацію під контролем за допомогою численних таблиць Excel і папок. Це
працювало, але було своєрідним керованим хаосом: інформація була розпорошена, і
щоб утримувати в голові цілісну картину, потрібні були постійні зусилля.

Я почав думати про компактний інструмент, який зібрав би ці процеси в одному
місці, — практичне робоче середовище для людей, які насправді керують малим
бізнесом.

#### Перша спроба

У 2018 році власник підприємства залучив сторонню команду програмістів для
розробки веб-застосунку на основі цих ідей. Я керував роботою і брав активну
участь у формуванні продукту.

Приблизно за пів року нам вдалося створити досить цікавий продукт. На жаль,
власник припинив фінансування проєкту, коли той дійшов до етапу тестування.
Застосунок так і не був запроваджений у постійну роботу, але ідеї, накопичений
досвід і напрацювання цього проєкту стали важливою основою для *Remember me*.

#### Чому асемблер

Асемблер цікавить мене з 1998 року — з епохи DOS і процесора Intel 8086.

Я пробував й інші мови, зокрема C і C++, але так і не зміг відійти від
асемблера. Він дає мені відчуття прямого контролю та свободи. Коли я пишу на
асемблері, мені здається, що я починаю думати як машина: розуміти її логіку
зсередини й ставати частиною процесу.

Саме тому *Remember me* написано повністю на чистому асемблері. Це був
свідомий вибір, у згоді з тим, як я ставився до програмування протягом усього
життя.

#### Створення Remember me

Протягом років я розробляв окремі модулі й поступово формував ідеї
застосунку. Я працював самостійно, без зовнішнього фінансування, жорстких
термінів і вимог замовника.

Об'єднання цих незалежно розроблених модулів в єдиний, повністю інтегрований
застосунок розпочалося влітку 2026 року. Результатом стала *Remember me*,
версія 10.710 — повноцінний застосунок у тому вигляді, в якому він існує
сьогодні.

Застосунок призначений для власників і керівників малих підприємств,
начальників підрозділів і працівників із закупівель. Він поєднує повсякденні
операційні завдання, зокрема:

- заявки, комерційні пропозиції та рахунки;
- поставки й виконання замовлень;
- закупівлі та складські операції;
- розрахунок заробітної плати;
- документообіг;
- підготовка даних для бухгалтера;
- управлінська інформація та аналітика.

*Remember me* не призначена замінювати бухгалтерське програмне забезпечення. Її
мета — впорядкувати операційну й управлінську інформацію, яка оточує щоденну
роботу підприємства, і полегшити роботу з нею.

Я хотів, щоб програма залишалася компактною, але мала суттєві функціональні та
обчислювальні можливості. Практична корисність і здатність упоратися з реальною
роботою були для мене важливішими, ніж створення великого універсального
продукту з надмірно широким інтерфейсом.

#### Роль ШІ-асистента

*Remember me* створено в тісній співпраці з ШІ-асистентом Claude, розробленим
компанією Anthropic. Я хочу описати цю співпрацю прямо.

Концепція, архітектура, функціональність і кожне рішення про те, як має
працювати програма, — мої. Я писав технічні завдання, формулював вимоги,
тестував кожну версію, повідомляв про помилки й вирішував, що приймається, а що
ні.

Значну частину коду було написано й налагоджено в діалозі з Claude. Я описував
завдання та очікувану поведінку, Claude пропонував і писав реалізацію, а я
перевіряв її на реальній роботі й повертав на доопрацювання, доки програма не
починала поводитися так, як задумано. Claude також допомагав знаходити багато
неочевидних помилок, підтримував інтерактивний процес налагодження, який часто
нагадував мені роботу із SoftICE, і пропонував технічні підходи до складних
задач. Англійську версію коментарів до вихідного коду також підготовлено за
допомогою Claude.

Я вважаю це чесним і справедливим описом того, як створювався проєкт, і гадаю,
що внесок Claude заслуговує на відкрите визнання. Проєкт у цілому, включно з
його напрямом, його недоліками та відповідальністю за публікацію, залишається
моїм.

#### Більше, ніж програма

Мені 51 рік, і *Remember me* — найскладніший та найамбітніший програмний проєкт,
який я створював. Багато в чому я бачу в ньому вершину свого шляху в
програмуванні.

З роками мій професійний досвід, звичка аналізувати та підхід до організації
бізнес-процесів стали частиною програми. Іноді мені здається, що я наче
клонував частину себе в програмне забезпечення: частину мого мислення, досвіду
і способу підходити до роботи перетворено на цифровий інструмент.

Саме звідси й назва *Remember me* («Пам'ятай мене»). Це не просто назва
продукту. Вона виражає щось особисте.

Я готуюся передати програму своєму підприємству для подальшого використання й
хочу зробити її вихідний код публічно доступним. Моя мета — не просто залучити
користувачів чи досягти комерційного успіху. Я хочу, щоб проєкт залишався
доступним, зрозумілим і здатним існувати далі, навіть коли я вже не зможу його
підтримувати.

Я вірю, що людина в певному сенсі продовжує жити, доки її пам'ятають. Можливо,
*Remember me* — це мій спосіб залишити після себе щось відчутне: не лише набір
вихідних файлів, а й свідчення того, як я думав, працював і намагався
розв'язувати задачі.

#### Про вихідний код

*Remember me* — остаточна назва продукту. Деякі внутрішні ідентифікатори та
назви у вихідному коді використовують робочу назву *Window_tabs* (наприклад,
модуль зберігання даних «Window_tabs DB»); це та сама програма.

Вихідний код опубліковано у двох виглядах, які містять **той самий програмний
код**:

- [`Source_Commented/`](Source_Commented/) — вихідний код із коментарями,
  призначений для вивчення програми. Коментарі пояснюють структуру коду та
  міркування, що стоять за окремими його розділами, а заголовок кожного модуля
  описує, що він робить і як збирається. Сподіваюся, це допоможе іншому
  програмісту розібратися в проєкті, навіть якщо він ніколи не зустрічав мене.
- [`Source_Build/`](Source_Build/) — той самий код без коментарів, який
  використовується для збирання виконуваного файлу (асемблер, яким я
  користуюся, обмежує довжину рядка вихідного коду, тому головний модуль із
  коментарями в такому вигляді зібрати не можна).

Готові об'єктні файли розміщено в [`Obj_Res/`](Obj_Res/). Інструкція зі
збирання, перелік інструментів і причини такого вибору наведені в
[README_BUILD.md](README_BUILD.md).

#### Ліцензія та важлива примітка

Вихідний код опубліковано на умовах [ліцензії MIT](LICENSE) (текст ліцензії
англійською мовою), щоб кожен, кому це цікаво, міг вивчати його, вчитися на
ньому, використовувати чи продовжити розвиток проєкту в майбутньому.

Будь ласка, прочитайте [DISCLAIMER.md](DISCLAIMER.md) перед використанням
програми для розрахунку заробітної плати, податків чи фінансових розрахунків.
Програма надається без жодних гарантій, а ставки та параметри, з якими вона
працює (зокрема внески ЄСВ, податок на доходи фізичних осіб, військовий збір,
мінімальна заробітна плата та прожитковий мінімум), змінюються з часом. Їх
завжди потрібно звіряти з чинним законодавством, а результати має перевіряти
кваліфікований бухгалтер.

#### Насамкінець

*Remember me* створювалася, щоб розв'язувати практичні проблеми, але стала
значно більшим, ніж інструмент для керування малим бізнесом. Це результат
багатьох років досвіду, наполегливості, допитливості та особистої відданості
програмуванню на асемблері.

**Якщо ця програма чи її вихідний код колись стануть комусь у пригоді, значить,
ця праця була недаремною.**

---

*Remember me — Версія 10.710 (2026)*\
*Автор: Андрій Ришков*\
*Миколаїв, Україна*

---

## Русский

### История проекта

#### Слово автора

**Автор:** Андрей Рышков\
**Николаев, Украина**

---

#### С чего всё началось

Идея *Remember me* появилась примерно в 2016 году, когда я работал менеджером
на небольшом предприятии, занимавшемся производством и металлообработкой.

Мои обязанности охватывали широкий круг бизнес-процессов: финансы, первичные
документы, договоры, входящие заказы, производство и отгрузку, закупки,
финансовый анализ, переписку и многое другое. Я пытался держать всю эту
информацию под контролем с помощью множества таблиц Excel и папок. Это
работало, но было своего рода управляемым хаосом: информация была разбросана, и
чтобы удерживать в голове целостную картину, требовались постоянные усилия.

Я начал думать о компактном инструменте, который собрал бы эти процессы в одном
месте, — практической рабочей среде для людей, которые на самом деле управляют
малым бизнесом.

#### Первая попытка

В 2018 году владелец предприятия привлёк стороннюю команду программистов для
разработки веб-приложения на основе этих идей. Я руководил работой и принимал
активное участие в формировании продукта.

Примерно за полгода нам удалось создать довольно интересный продукт. К
сожалению, владелец прекратил финансирование проекта, когда тот дошёл до этапа
тестирования. Приложение так и не было введено в постоянную эксплуатацию, но
идеи, накопленный опыт и наработки этого проекта стали важной основой для
*Remember me*.

#### Почему ассемблер

Ассемблер интересует меня с 1998 года — с эпохи DOS и процессора Intel 8086.

Я пробовал и другие языки, в том числе C и C++, но так и не смог отойти от
ассемблера. Он даёт мне ощущение прямого контроля и свободы. Когда я пишу на
ассемблере, мне кажется, что я начинаю думать как машина: понимать её логику
изнутри и становиться частью процесса.

Именно поэтому *Remember me* написана целиком на чистом ассемблере. Это был
осознанный выбор, в согласии с тем, как я относился к программированию всю
жизнь.

#### Создание Remember me

На протяжении лет я разрабатывал отдельные модули и постепенно формировал идеи
приложения. Я работал самостоятельно, без внешнего финансирования, жёстких
сроков и требований заказчика.

Объединение этих независимо разработанных модулей в единое, полностью
интегрированное приложение началось летом 2026 года. Результатом стала
*Remember me*, версия 10.710 — законченное приложение в том виде, в каком оно
существует сегодня.

Приложение предназначено для владельцев и руководителей малых предприятий,
начальников подразделений и сотрудников по закупкам. Оно объединяет повседневные
операционные задачи, такие как:

- заявки, коммерческие предложения и счета;
- поставки и выполнение заказов;
- закупки и складские операции;
- расчёт заработной платы;
- документооборот;
- подготовка данных для бухгалтера;
- управленческая информация и аналитика.

*Remember me* не предназначена для замены бухгалтерского программного
обеспечения. Её цель — упорядочить операционную и управленческую информацию,
окружающую ежедневную работу предприятия, и облегчить работу с ней.

Я хотел, чтобы программа оставалась компактной, но обладала существенными
функциональными и вычислительными возможностями. Практическая польза и
способность справляться с реальной работой были для меня важнее, чем создание
большого универсального продукта с излишне широким интерфейсом.

#### Роль ИИ-ассистента

*Remember me* создана в тесном сотрудничестве с ИИ-ассистентом Claude,
разработанным компанией Anthropic. Я хочу описать это сотрудничество прямо.

Концепция, архитектура, функциональность и каждое решение о том, как должна
работать программа, — мои. Я писал технические задания, формулировал
требования, тестировал каждую версию, сообщал об ошибках и решал, что
принимается, а что нет.

Значительная часть кода была написана и отлажена в диалоге с Claude. Я описывал
задачу и ожидаемое поведение, Claude предлагал и писал реализацию, а я
проверял её на реальной работе и возвращал на доработку, пока программа не
начинала вести себя так, как задумано. Claude также помогал находить многие
неочевидные ошибки, поддерживал интерактивный процесс отладки, который часто
напоминал мне работу со SoftICE, и предлагал технические подходы к сложным
задачам. Английская версия комментариев к исходному коду также подготовлена при
помощи Claude.

Я считаю это честным и справедливым описанием того, как создавался проект, и
думаю, что вклад Claude заслуживает открытого признания. Проект в целом,
включая его направление, его недостатки и ответственность за публикацию,
остаётся моим.

#### Больше, чем программа

Мне 51 год, и *Remember me* — самый сложный и самый амбициозный программный
проект из всех, что я создавал. Во многом я вижу в нём вершину своего пути в
программировании.

С годами мой профессиональный опыт, привычка анализировать и подход к
организации бизнес-процессов стали частью программы. Порой мне кажется, что я
как будто клонировал часть себя в программное обеспечение: часть моего
мышления, опыта и способа подходить к работе превращена в цифровой инструмент.

Отсюда и название *Remember me* («Помни меня»). Это не просто название
продукта. Оно выражает нечто личное.

Я готовлюсь передать программу своему предприятию для дальнейшего использования
и хочу сделать её исходный код общедоступным. Моя цель — не просто привлечь
пользователей или добиться коммерческого успеха. Я хочу, чтобы проект
оставался доступным, понятным и способным существовать дальше, даже когда я
больше не смогу его поддерживать.

Я верю, что человек в известном смысле продолжает жить, пока его помнят. Быть
может, *Remember me* — это мой способ оставить после себя нечто осязаемое: не
только набор исходных файлов, но и свидетельство того, как я думал, работал и
пытался решать задачи.

#### Об исходном коде

*Remember me* — окончательное название продукта. Некоторые внутренние
идентификаторы и названия в исходном коде используют рабочее название
*Window_tabs* (например, модуль хранения данных «Window_tabs DB»); это та же
самая программа.

Исходный код опубликован в двух видах, которые содержат **один и тот же
программный код**:

- [`Source_Commented/`](Source_Commented/) — исходный код с комментариями,
  предназначенный для изучения программы. Комментарии объясняют структуру кода и
  соображения, стоящие за отдельными его разделами, а заголовок каждого модуля
  описывает, что он делает и как собирается. Надеюсь, это поможет другому
  программисту разобраться в проекте, даже если он никогда не встречал меня.
- [`Source_Build/`](Source_Build/) — тот же код без комментариев, который
  используется для сборки исполняемого файла (ассемблер, которым я пользуюсь,
  ограничивает длину строки исходного кода, поэтому главный модуль с
  комментариями в таком виде собрать нельзя).

Готовые объектные файлы размещены в [`Obj_Res/`](Obj_Res/). Инструкция по
сборке, перечень инструментов и причины такого выбора приведены в
[README_BUILD.md](README_BUILD.md).

#### Лицензия и важное примечание

Исходный код опубликован на условиях [лицензии MIT](LICENSE) (текст лицензии на
английском языке), чтобы каждый, кому это интересно, мог изучать его, учиться
на нём, использовать или продолжить развитие проекта в будущем.

Пожалуйста, прочитайте [DISCLAIMER.md](DISCLAIMER.md) перед использованием
программы для расчёта заработной платы, налогов или финансовых расчётов.
Программа предоставляется без каких-либо гарантий, а ставки и параметры, с
которыми она работает (в частности взносы ЕСВ, налог на доходы физических лиц,
военный сбор, минимальная заработная плата и прожиточный минимум), со временем
меняются. Их всегда необходимо сверять с действующим законодательством, а
результаты должен проверять квалифицированный бухгалтер.

#### В заключение

*Remember me* создавалась, чтобы решать практические задачи, но стала гораздо
большим, чем инструмент для управления малым бизнесом. Это результат многих лет
опыта, упорства, любознательности и личной преданности программированию на
ассемблере.

**Если эта программа или её исходный код когда-нибудь пригодятся кому-то, значит,
эта работа была не напрасной.**

---

*Remember me — Версия 10.710 (2026)*\
*Автор: Андрей Рышков*\
*Николаев, Украина*
