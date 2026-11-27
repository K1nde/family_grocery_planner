# Руководство по стилю маскота Сэма (Mascot & Illustration Guidelines)

Этот документ описывает визуальный язык, правила персонажа и точный промпт-паттерн для создания иллюстраций маскота **Сэма** в стиле **Notion**. 

---

## 1. Личность и концепт персонажа

* **Имя**: Сэм (Sam).
* **Архетип**: Организованный хранитель домашнего уюта, планировщик семейных покупок.
* **Характер**: Дружелюбный, внимательный к деталям, немного задумчивый и самоироничный. Любит порядок в делах, свежую выпечку и семейные ужины.

---

## 2. Модельный лист персонажа (Character Model Sheet)

| Элемент | Правило отрисовки | Ошибки, которых следует избегать |
|---|---|---|
| **Шапка-бини** | Мягкая вязаная шапка со **строго гладким отворотом** (чистый контур ткани). | ❌ **Запрещено рисовать вертикальные полоски/рубчик** на отвороте шапки. |
| **Волосы** | Живые непослушные прядки, выглядывающие из-под шапки спереди и с боков. | ❌ Слишком реалистичные или зализанные волосы. |
| **Лицо и глаза** | Большие круглые мультяшные глаза с черными зрачками (дудл-пропорции), маленький носик, деликатные штрихи румянца на щечках. | ❌ Взрослые/реалистичные черты лица, ресницы, зловещие тени. |
| **Пропорции** | Очаровательные дудл-пропорции: увеличенная выразительная голова (~1:3 к телу), пухлые простые кисти рук. | ❌ Анатомически точный реализм или гипертрофированные «Corporate Memphis» пропорции (гигантские ноги/руки). |
| **Одежда** | Свободный свитшот/свитер оверсайз со спущенным плечом, мешковатые брюки с подворотами на щиколотках, лаконичные кеды/кроссовки. | ❌ Сложные принты, логотипы, молнии, пуговицы. |

---

## 3. ДНК стиля Notion (Black & White Ink Line Art)

1. **Техника**: Имитация рисунка черной тушью пером на белой бумаге (автор оригинального стиля Notion — Роман Мурадов).
2. **Контур**: Живая, уверенная линия толщиной 2–3px (на холсте 1024×1024). Без эффекта шероховатого мела или карандашной пыли.
3. **Монохром**: Только чистый черный цвет контура (`#000000`) и чистый белый фон (`#FFFFFF`). 
4. **Никаких заливок**: Никакого серого цвета, градиентов, 3D-объема, штриховки теней или текстур.
5. **Тематика**: Бытовые семейные сюжеты (продукты, покупки, крафтовые пакеты, багеты, зелень, блокноты со списками).

---

## 4. Эталонные изображения (Reference Images)

При генерации любых новых иллюстраций **обязательно** передавать пути к этим эталонам в качестве входного `ImagePaths`:

1. **Базовый эталон внешности (пустой пакет)**:  
   `/Users/sastapov/.gemini/antigravity/brain/a44fce0e-c49e-4dc1-b6c7-e7eb523fbeb2/mascot_empty_bag_1791924636776.jpg`
2. **Эталон динамики и эмоции (полный пакет)**:  
   `/Users/sastapov/.gemini/antigravity/brain/a44fce0e-c49e-4dc1-b6c7-e7eb523fbeb2/sam_smooth_full_bag_1791926734941.jpg`
3. **Эталон позы размышления (блокнот)**:  
   `/Users/sastapov/.gemini/antigravity/brain/a44fce0e-c49e-4dc1-b6c7-e7eb523fbeb2/sam_smooth_no_lists_1791926753340.jpg`

---

## 5. Формула и шаблон промпта для генерации (Prompt Template)

```text
Prompt:
Minimalist Notion style line art illustration by Roman Muradov.
Character: A whimsical, charming cartoon character named Sam wearing a cozy minimalist oversized sweater, loose cuffed pants, simple sneakers, and a cozy beanie hat with a COMPLETELY SMOOTH PLAIN BRIM (NO vertical lines, NO stripes, NO ribbing on the beanie brim).
Pose / Action: [ОПИСАНИЕ СЮЖЕТА, НАПРИМЕР: Sam happily carrying a bag / Sam sitting with a checklist].
Style: Expressive, quirky, delightful Notion doodle aesthetic. Pure black ink line drawing on a pure solid white background, flat black outlines, zero color, zero gray fills, zero gradients, zero shading, clean graphic vector lineart style, empty state illustration.

ImagePaths: [
  "/Users/sastapov/.gemini/antigravity/brain/a44fce0e-c49e-4dc1-b6c7-e7eb523fbeb2/mascot_empty_bag_1791924636776.jpg"
]
```

---

## 6. Технический пайплайн интеграции во Flutter

1. **Конвертация в прозрачный PNG**:
   Сгенерированный JPEG (`1024×1024`) конвертируется скриптом `scratch/convert_notion_art_to_png.py`. 
   Белый фон удаляется, а линии туши сохраняют субпиксельное сглаживание (alpha-канал). Файл сжимается до ~60 КБ.
2. **Размещение в проекте**:
   Файлы помещаются в `lib/assets/images/` и регистрируются в `MascotAssets`:
   - `lib/assets/images/sam_welcome.png` — Экран входа / авторизации (Сэм приветливо встречает и машет рукой)
   - `lib/assets/images/sam_welcome_family.png` — Welcome слайд 1: семейный доступ, QR-приглашение и синхронизация списков
   - `lib/assets/images/sam_welcome_cloud.png` — Welcome слайд 2: сканер штрихкодов, голосовой ввод, магазины и теги в облаке
   - `lib/assets/images/sam_welcome_budget.png` — Welcome слайд 3: контроль семейного бюджета, чек и статистика расходов
   - `lib/assets/images/sam_create_family.png` — Создание семьи (Сэм с семейным домиком и сердечком)
   - `lib/assets/images/sam_join_family.png` — Присоединение к семье (Сэм с открытым конвертом-приглашением)
   - `lib/assets/images/sam_empty_bag.png` — Список товаров пуст
   - `lib/assets/images/sam_all_done.png` — Все товары внутри конкретного списка куплены (Сэм с полным пакетом)
   - `lib/assets/images/sam_all_lists_done.png` — Все списки покупок завершены (Сэм с отмеченным мастер-чеклистом и кружкой)
   - `lib/assets/images/sam_empty_lists.png` — Нет списков покупок
   - `lib/assets/images/sam_empty_stats.png` — Нет данных в статистике
   - `lib/assets/images/sam_empty_tags_stores.png` — Нет кастомных магазинов или тегов
   - `lib/assets/images/sam_empty_search.png` — Ничего не найдено в поиске / фильтре
3. **Адаптация к тёмной теме**:
   Виджет `MascotIllustration` автоматически окрашивает прозрачный PNG:
   - В светлой теме: контур `#111111` (глубокий угольный цвет текста);
   - В тёмной теме: контур `#E8EAE8` (мягкий светлый контур) через `ColorFilter.mode(inkColor, BlendMode.srcIn)`.
