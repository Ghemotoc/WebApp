/*
 * Migration: the Spanish words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Spain and Mexico (story S1-E18-10; Robert, 23 Dec 2026, 06:45 UTC: Spanish is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/es/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: Spanish stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Spain and Mexico.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the Spanish names.
 *   2. The emergency number, helplines and reporting page for Spain and Mexico (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in Spanish, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in Spanish, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/675-spanish-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('es', given.name)
from (values
  ('literary_fiction', 'Ficción literaria'),
  ('contemporary_fiction', 'Ficción contemporánea'),
  ('historical_fiction', 'Ficción histórica'),
  ('family_saga', 'Saga familiar'),
  ('coming_of_age', 'Paso a la madurez'),
  ('womens_fiction', 'Narrativa femenina'),
  ('psychological_fiction', 'Ficción psicológica'),
  ('philosophical_fiction', 'Ficción filosófica'),
  ('political_fiction', 'Ficción política'),
  ('biographical_fiction', 'Ficción biográfica'),
  ('religious_fiction', 'Ficción religiosa y espiritual'),
  ('lgbtq_fiction', 'Ficción LGBTQ+'),
  ('war_fiction', 'Ficción bélica y militar'),
  ('westerns', 'Wéstern'),
  ('sea_stories', 'Historias del mar'),
  ('action_adventure', 'Acción y aventura'),
  ('humorous_fiction', 'Ficción humorística'),
  ('satire', 'Sátira'),
  ('absurdist_fiction', 'Ficción del absurdo'),
  ('experimental_fiction', 'Ficción experimental'),
  ('magical_realism', 'Realismo mágico'),
  ('short_stories', 'Cuentos'),
  ('flash_fiction', 'Microrrelatos'),
  ('novellas', 'Novelas cortas'),
  ('epistolary_fiction', 'Ficción epistolar'),
  ('folklore', 'Folclore y leyendas'),
  ('myth_retellings', 'Mitos reinventados'),
  ('fables', 'Fábulas'),
  ('holiday_stories', 'Historias de Navidad y fiestas'),
  ('crime', 'Novela negra y policíaca'),
  ('mystery', 'Misterio'),
  ('detective_fiction', 'Detectives'),
  ('cosy_mystery', 'Misterio acogedor'),
  ('police_procedural', 'Novela policial de procedimiento'),
  ('historical_mystery', 'Misterio histórico'),
  ('noir', 'Noir'),
  ('heist', 'Robos y atracos'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Thriller psicológico'),
  ('domestic_thriller', 'Thriller doméstico'),
  ('legal_thriller', 'Thriller legal'),
  ('political_thriller', 'Thriller político'),
  ('medical_thriller', 'Thriller médico'),
  ('techno_thriller', 'Tecnothriller'),
  ('espionage', 'Espionaje'),
  ('suspense', 'Suspenso'),
  ('horror', 'Terror'),
  ('psychological_horror', 'Terror psicológico'),
  ('gothic', 'Gótico'),
  ('ghost_stories', 'Historias de fantasmas'),
  ('cosmic_horror', 'Terror cósmico'),
  ('folk_horror', 'Terror folclórico'),
  ('paranormal', 'Paranormal'),
  ('vampires', 'Vampiros'),
  ('shapeshifters', 'Hombres lobo y cambiaformas'),
  ('zombies', 'Zombis'),
  ('fantasy', 'Fantasía'),
  ('epic_fantasy', 'Fantasía épica'),
  ('high_fantasy', 'Alta fantasía'),
  ('urban_fantasy', 'Fantasía urbana'),
  ('dark_fantasy', 'Fantasía oscura'),
  ('historical_fantasy', 'Fantasía histórica'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Espada y brujería'),
  ('cosy_fantasy', 'Fantasía acogedora'),
  ('portal_fantasy', 'Fantasía de portales'),
  ('fairy_tale_retellings', 'Cuentos de hadas reinventados'),
  ('superheroes', 'Superhéroes'),
  ('litrpg', 'LitRPG y GameLit'),
  ('science_fiction', 'Ciencia ficción'),
  ('space_opera', 'Ópera espacial'),
  ('hard_science_fiction', 'Ciencia ficción dura'),
  ('military_science_fiction', 'Ciencia ficción militar'),
  ('cyberpunk', 'Ciberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Distopía'),
  ('utopian', 'Utopía'),
  ('post_apocalyptic', 'Postapocalíptico'),
  ('time_travel', 'Viajes en el tiempo'),
  ('alien_contact', 'Contacto extraterrestre'),
  ('alternative_history', 'Ucronía'),
  ('climate_fiction', 'Ficción climática'),
  ('romance', 'Romance'),
  ('contemporary_romance', 'Romance contemporáneo'),
  ('historical_romance', 'Romance histórico'),
  ('regency_romance', 'Romance de la Regencia'),
  ('romantic_comedy', 'Comedia romántica'),
  ('romantic_suspense', 'Suspenso romántico'),
  ('paranormal_romance', 'Romance paranormal'),
  ('fantasy_romance', 'Fantasía romántica'),
  ('science_fiction_romance', 'Romance de ciencia ficción'),
  ('dark_romance', 'Dark romance'),
  ('lgbtq_romance', 'Romance LGBTQ+'),
  ('sports_romance', 'Romance deportivo'),
  ('erotic_romance', 'Romance erótico'),
  ('erotica', 'Erótica'),
  ('young_adult', 'Juvenil'),
  ('ya_contemporary', 'Juvenil contemporáneo'),
  ('ya_fantasy', 'Fantasía juvenil'),
  ('ya_romance', 'Romance juvenil'),
  ('ya_science_fiction', 'Ciencia ficción juvenil'),
  ('ya_dystopian', 'Distopía juvenil'),
  ('ya_mystery_thriller', 'Misterio y thriller juvenil'),
  ('ya_horror', 'Terror juvenil'),
  ('ya_paranormal', 'Paranormal juvenil'),
  ('ya_historical', 'Histórico juvenil'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Ficción infantil'),
  ('middle_grade', 'De 8 a 12 años'),
  ('picture_books', 'Libros ilustrados'),
  ('early_readers', 'Primeras lecturas'),
  ('fairy_tales', 'Cuentos de hadas'),
  ('bedtime_stories', 'Cuentos para dormir'),
  ('animal_stories', 'Historias de animales'),
  ('childrens_adventure', 'Aventuras infantiles'),
  ('childrens_fantasy', 'Fantasía infantil'),
  ('childrens_mystery', 'Misterio infantil'),
  ('school_stories', 'Historias de escuela'),
  ('funny_stories_for_children', 'Historias divertidas para niños'),
  ('lyric_poetry', 'Poesía lírica'),
  ('free_verse', 'Verso libre'),
  ('sonnets', 'Sonetos'),
  ('haiku', 'Haikus'),
  ('narrative_poetry', 'Poesía narrativa'),
  ('epic_poetry', 'Poesía épica'),
  ('prose_poetry', 'Poemas en prosa'),
  ('ballads', 'Baladas'),
  ('odes', 'Odas'),
  ('elegies', 'Elegías'),
  ('epigrams', 'Epigramas'),
  ('spoken_word', 'Spoken word'),
  ('love_poetry', 'Poesía amorosa'),
  ('nature_poetry', 'Poesía de la naturaleza'),
  ('spiritual_poetry', 'Poesía espiritual'),
  ('political_poetry', 'Poesía política'),
  ('humorous_poetry', 'Poesía humorística'),
  ('experimental_poetry', 'Poesía experimental'),
  ('poetry_for_children', 'Poesía infantil'),
  ('erotic_poetry', 'Poesía erótica'),
  ('plays', 'Obras de teatro'),
  ('screenplays', 'Guiones de cine'),
  ('monologues', 'Monólogos'),
  ('personal_essays', 'Ensayos personales'),
  ('literary_essays', 'Ensayos literarios'),
  ('humorous_essays', 'Ensayos humorísticos'),
  ('memoir', 'Memorias'),
  ('autobiography', 'Autobiografía'),
  ('biography', 'Biografía'),
  ('letters_and_diaries', 'Cartas y diarios'),
  ('travel_writing', 'Literatura de viajes'),
  ('nature_writing', 'Naturaleza y medio ambiente'),
  ('food_writing', 'Comida y bebida'),
  ('history', 'Historia'),
  ('military_history', 'Historia militar'),
  ('true_crime', 'Crímenes reales'),
  ('philosophy', 'Filosofía'),
  ('religion_and_spirituality', 'Religión y espiritualidad'),
  ('psychology', 'Psicología'),
  ('self_help', 'Autoayuda'),
  ('health_and_wellbeing', 'Salud y bienestar'),
  ('parenting_and_family', 'Crianza y familia'),
  ('popular_science', 'Divulgación científica'),
  ('politics_and_society', 'Política y sociedad'),
  ('cultural_criticism', 'Crítica cultural'),
  ('literary_criticism', 'Crítica literaria'),
  ('arts_and_music', 'Arte y música'),
  ('film_and_television', 'Cine y televisión'),
  ('sport', 'Deporte'),
  ('business_and_economics', 'Negocios y economía'),
  ('writing_and_craft', 'El oficio de escribir'),
  ('cookery', 'Cocina'),
  ('crafts_and_making', 'Manualidades'),
  ('home_and_garden', 'Hogar y jardín')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'es';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('es', given.name)
from (values
  ('feel_good', 'Reconfortante'),
  ('sad', 'Triste'),
  ('scary', 'De miedo'),
  ('raw', 'Crudo'),
  ('twisty', 'Con giros'),
  ('dark', 'Oscuro'),
  ('hopeful', 'Esperanzador'),
  ('cosy', 'Acogedor'),
  ('funny', 'Divertido'),
  ('romantic', 'Romántico'),
  ('tense', 'Tenso'),
  ('nostalgic', 'Nostálgico')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'es';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'es', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Amor'),
  ('Marriage', 'Matrimonio'),
  ('Family', 'Familia'),
  ('Childhood', 'Infancia'),
  ('Youth', 'Juventud'),
  ('Old age', 'Vejez'),
  ('Friendship', 'Amistad'),
  ('Death', 'Muerte'),
  ('Grief', 'Duelo'),
  ('Faith', 'Fe'),
  ('Nature', 'Naturaleza'),
  ('The sea', 'El mar'),
  ('Animals', 'Animales'),
  ('War', 'Guerra'),
  ('Revolution', 'Revolución'),
  ('History', 'Historia'),
  ('Politics', 'Política'),
  ('Power', 'Poder'),
  ('Social class', 'Clase social'),
  ('Poverty', 'Pobreza'),
  ('Wealth', 'Riqueza'),
  ('Rural life', 'Vida rural'),
  ('City life', 'Vida urbana'),
  ('Women''s lives', 'Vida de las mujeres'),
  ('Injustice', 'Injusticia'),
  ('Crime', 'Crimen'),
  ('Justice', 'Justicia'),
  ('Revenge', 'Venganza'),
  ('Honour', 'Honor'),
  ('Betrayal', 'Traición'),
  ('Jealousy', 'Celos'),
  ('Ambition', 'Ambición'),
  ('Morality', 'Moral'),
  ('Guilt', 'Culpa'),
  ('Madness', 'Locura'),
  ('Dreams', 'Sueños'),
  ('Memory', 'Memoria'),
  ('Exile', 'Exilio'),
  ('Homeland', 'Patria'),
  ('Emigration', 'Emigración'),
  ('National identity', 'Identidad nacional'),
  ('Freedom', 'Libertad'),
  ('Slavery', 'Esclavitud'),
  ('Colonialism', 'Colonialismo'),
  ('Adventure', 'Aventura'),
  ('Journey', 'Viaje'),
  ('The supernatural', 'Lo sobrenatural'),
  ('Myth', 'Mito'),
  ('Legend', 'Leyenda'),
  ('Magic', 'Magia'),
  ('Heroes', 'Héroes'),
  ('Humour', 'Humor'),
  ('Melancholy', 'Melancolía'),
  ('Loneliness', 'Soledad'),
  ('Art and artists', 'Arte y artistas'),
  ('Education', 'Educación'),
  ('Science', 'Ciencia'),
  ('Mysticism', 'Misticismo'),
  ('Desire', 'Deseo'),
  ('Beauty', 'Belleza'),
  ('Time', 'Tiempo'),
  ('Seasons', 'Estaciones'),
  ('Mountains', 'Montañas'),
  ('Folk tradition', 'Tradición popular'),
  ('Ancient world', 'Mundo antiguo'),
  ('Middle Ages', 'Edad Media'),
  ('16th century', 'Siglo XVI'),
  ('17th century', 'Siglo XVII'),
  ('18th century', 'Siglo XVIII'),
  ('19th century', 'Siglo XIX'),
  ('20th century', 'Siglo XX'),
  ('public domain', 'Dominio público')
) as given (english_name, name)
join public.tag_names as english
  on english.language_code = 'en' and english.normalised_name = public.normalise_tag(given.english_name)
on conflict do nothing;

/* ---------- 2. Help numbers ---------- */

-- One country at a time, and only when it has no contacts yet, so what staff entered stays.
insert into public.safety_contacts
  (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro, confidence,
   last_checked_on, checked_by)
select given.country_code, given.kind::public.safety_contact_kind, given.position, given.label,
  given.phone_number, given.link, given.opening_hours, given.opening_hours_ro, given.confidence,
  date '2026-12-24', 'SAFETY, 24 Dec 2026'
from (values
  ('ES', 'emergency', 1, 'Emergencias 112', '112', 'https://www.sanidad.gob.es/linea024/home.htm', null, null, 'High'),
  ('ES', 'child_helpline', 1, 'Teléfono ANAR', '900 20 20 10', 'https://www.anar.org/', '24/7', '24/7', 'High'),
  ('ES', 'csam_hotline', 1, 'INCIBE', null, 'https://www.incibe.es/en/minors/hotline', 'Online', 'Online', 'High'),
  ('ES', 'crisis_youth', 1, 'Línea 024', '024', 'https://www.sanidad.gob.es/linea024/home.htm', '24/7', '24/7', 'High'),
  ('MX', 'emergency', 1, 'Emergencias 911', '911', 'https://www.unicef.org/mexico/historias/%C2%BFc%C3%B3mo-ense%C3%B1ar-ni%C3%B1as-ni%C3%B1os-y-adolescentes-usar-el-911', null, null, 'High'),
  ('MX', 'child_helpline', 1, 'Línea de la Vida (todas las edades)', '800 911 2000', 'https://findahelpline.com/es-ES/countries/mx', '24/7', '24/7', 'Medium'),
  ('MX', 'csam_hotline', 1, 'Te Protejo México', null, 'https://teprotejomexico.org/reporta-material-de-abuso-sexual-infantil/', 'Online', 'Online', 'High')
) as given (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro,
  confidence)
where not exists (
  select 1 from public.safety_contacts as present where present.country_code = given.country_code
);

/* ---------- 3. Help, questions and the home page ---------- */

/**
 * pg_temp.add_translation: publishes, from today, the translation of one entry that has none yet. A
 * temporary function.
 * Inputs: the kind ('help_page', 'question' or 'home_page'), the entry's key, the language and the
 * content in the same fields as the English entry.
 * Returns nothing. It does nothing when the entry already has a version in that language, a draft
 * included, so what staff wrote stays.
 * Errors: none of its own; the checks on cms_versions refuse a wrong kind, key or language.
 */
create function pg_temp.add_translation(kind text, page_key text, page_language text, page_content jsonb)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select kind, page_key, null, page_language, page_content, 'published', public.romania_today(),
    clock_timestamp()
  where not exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = kind and versions.entry_key = page_key
      and versions.market_code is null and versions.language_code = page_language
  );
$$;

-- Help pages: key, title, section, whether it is legal wording, and the text in Markdown.
select pg_temp.add_translation('help_page', given.page_key, 'es',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Primeros pasos$w$, 'Para empezar', false,
   $w$## Tu cuenta

Regístrate con un correo electrónico, Google, Microsoft o Discord. Da tu fecha de nacimiento completa y elige un nombre de usuario. Puedes agregar un seudónimo más adelante.

## Escribir tu primera historia

1. Abre **Escribir** y elige **Historia nueva**.
2. Ponle un título, una sinopsis, una categoría, un idioma y una clasificación.
3. Escribe el capítulo uno. El borrador se guarda mientras escribes y es privado hasta que lo publicas.

## Leer

Encuentra historias por categoría, popularidad o fecha en [Leer](/discover). Sigue a alguien que escribe para enterarte de sus capítulos nuevos.

## ¿Necesitas otra cosa?

Lee [cómo funcionan las denuncias](/help/reporting-and-safety) o [escríbenos](/contact).$w$),
  ('how-to-block-someone', $w$Bloquear a alguien$w$, 'Cómo se hace', false,
   $w$El bloqueo es inmediato y la otra persona no recibe ningún aviso.

## Bloquear desde un perfil

1. Abre el perfil de la persona.
2. En **¿Algo va mal aquí?**, pulsa **Bloquear** con su nombre.
3. Pulsa **Bloquear** otra vez para confirmar.

## Bloquear desde un chat

En la **Bandeja de entrada**, abre el chat, abre **Más** y pulsa **Bloquear**.

## Qué hace un bloqueo

- Ninguna de las dos personas ve el perfil, las historias ni los capítulos de la otra.
- Ninguna puede seguir a la otra, y si alguna la seguía, deja de seguirla.
- La persona bloqueada no puede enviarte mensajes.

## Desbloquear

Pulsa **Desbloquear** en su perfil o abre **Cuentas bloqueadas** en [Configuración](/settings#privacy).

¿Alguien no respeta las normas? [Denúncialo](/help/how-to-report-something) también, para que el equipo de moderación pueda actuar.$w$),
  ('how-to-change-username-and-avatar', $w$Cambiar el nombre de usuario, el seudónimo o el avatar$w$, 'Cómo se hace', false,
   $w$Están en [Configuración](/settings#profile), en **Perfil**. Otras personas los ven, así que nunca hace falta un nombre real.

## Nombre de usuario

Con él te encuentran y te mencionan. Tiene entre 3 y 30 caracteres y no lleva espacios. Escribe uno nuevo y pulsa **Guardar**. Se puede cambiar una vez cada 30 días, y la página muestra la próxima fecha.

## Seudónimo

El seudónimo es opcional. Aparece en las historias en lugar del nombre de usuario. Si está vacío, se ve el nombre de usuario. También se cambia una vez cada 30 días.

## Si no se acepta un nombre

Los nombres con groserías y los que parecen de nuestro equipo están bloqueados. Si nos equivocamos, pulsa **Pide que el equipo de moderación lo revise**.

## Avatar

1. Busca **Avatar** y elige la cara, el pelo, los lentes y los colores, o pulsa **Sorpréndeme**.
2. Pulsa **Guardar el avatar**.

Los avatares son dibujos, así que no hay que subir ninguna foto. Para volver a las iniciales, pulsa **Usar mis iniciales**. Elige el círculo que llevan detrás en **Color de las iniciales**.

## Frase de presentación y biografía

La frase de presentación es una línea debajo del nombre, de hasta 80 caracteres. La biografía tiene hasta 300. Los dos son públicos, así que no pongas la dirección, la escuela ni el teléfono.$w$),
  ('how-to-choose-who-reads', $w$Elegir quién lee una historia, terminarla o retirarla$w$, 'Cómo se hace', false,
   $w$Quien escribe decide quién lee su historia y puede cambiarlo en cualquier momento.

## Elegir quién puede leerla

Abre **Configuración de la historia** y busca **Quién puede leerla**.

- **Pública**: aparece en Leer, en la búsqueda, en las etiquetas y en el perfil.
- **Solo con enlace**: solo pueden leerla las personas que tienen el enlace.
- **Privada**: solo puedes leerla tú, aunque tenga capítulos publicados.

## Marcar una historia como terminada

Cuando publiques el capítulo final, activa **Este es el último capítulo**. La historia aparece entonces como **Terminada**. Para escribir más, vuelve a poner **Estado** en **En curso** en **Configuración de la historia**.

## Retirar un capítulo

En **Administrar los capítulos**, abre el menú del capítulo y pulsa **Retirar**. Los lectores ya no pueden abrirlo. Sus comentarios se ocultan, no se eliminan.

## Eliminar un capítulo

En el mismo menú, pulsa **Eliminar**. Los lectores dejan de verlo al momento. Se queda 30 días en **Eliminados hace poco**, y con **Recuperar** vuelve. Después desaparece para siempre.

## Eliminar una historia

1. En **Configuración de la historia**, busca **Eliminar esta historia** y pulsa **Eliminar la historia**.
2. Escribe el título para confirmar.

Los capítulos y todos sus comentarios se eliminan con ella. **Deshacer** funciona durante 30 días. Para conservar una copia, [descarga antes la historia](/help/how-to-download-data).$w$),
  ('how-to-class-space', $w$Unirse a un espacio de clase o dirigir uno$w$, 'Cómo se hace', false,
   $w$Un espacio privado para una sola clase de la escuela. Nada de lo que hay dentro es público, y no tiene publicidad ni patrocinadores.

## Entrar como estudiante

1. Abre el enlace que compartió tu docente, o abre **Comunidad** en la barra superior y elige **Unirse a una clase**.
2. Escribe el **Código de clase** que te dio. Los guiones son opcionales.
3. Pulsa **Buscar la clase** y luego **Unirse a la clase**.

¿Todavía no tienes cuenta? El código de clase también es una invitación: regístrate con él y la clase se abre en cuanto existe la cuenta.

## Dirigir uno como docente

1. Abre [Configuración](/settings) y busca **Distintivo Docente**. Confirma un correo electrónico de la escuela o sube una prueba de que das clases. Revisamos la prueba en unos dos días hábiles.
2. Crea el espacio de clase y genera un código de clase.
3. Comparte el código o imprime la hoja de invitación para la clase.

La persona docente modera. La clase comparte historias, organiza concursos de escritura y recibe diplomas.$w$),
  ('how-to-comments-and-reactions', $w$Comentarios, me gusta y reacciones$w$, 'Cómo se hace', false,
   $w$Cuéntales a quienes escriben qué te pareció. Sé amable: una persona lee cada denuncia.

## Dar me gusta a un capítulo

Al final de un capítulo, pulsa **Me gusta este capítulo**.

## Comentar

1. Debajo del capítulo, escribe en **Escribe un comentario**.
2. Si revela algo de la historia, marca **Ocultar como spoiler**.
3. Pulsa **Publicar el comentario**.

Para un solo párrafo, usa **Comentar este párrafo**, a su lado. Para contestarle a alguien, pulsa **Responder** debajo del comentario.

## Reaccionar

Pulsa **Agregar una reacción** en un comentario y elige una: Corazón, Fuego, Risa, Asombro, Tristeza o Estrella. Púlsala otra vez para quitarla.

## Para quien escribe

En **Configuración de la historia**, **Quién puede comentar** tiene tres opciones: **Cualquiera**, **Solo seguidores** o **Nadie**. **Pausar los comentarios nuevos** los detiene por un tiempo. Los comentarios que no respetan las normas se pueden [denunciar](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Portadas e imágenes$w$, 'Cómo se hace', false,
   $w$Cada historia tiene una portada, y los capítulos pueden llevar imágenes. Una imagen se ve en cuanto se sube.

## Elegir una portada

- **Portada automática**: se hace a partir del título. No tienes que hacer nada.
- **Dibujar una portada**: elige uno de los fondos y, si quieres, **Cambiar los colores**. No necesita derechos de imagen y se ve al momento.
- **Subir una imagen**: guarda primero la historia y luego sube la imagen en **Configuración de la historia**.
- **Canva**: en **Configuración de la historia**, conecta una cuenta de Canva y diseña allí. Pulsa Volver en Canva para traer la portada.

Cambia la portada cuando quieras en **Configuración de la historia**.

## Cambiar el aspecto del título

En **Estilo**, elige **Etiqueta**, **Título grande**, **Inicial**, **Imagen** o **Personalizada**. **Personalizada** muestra la imagen que subiste sin ningún título encima. Pulsa **Usar la portada automática** para volver atrás.

## Agregar una imagen a un capítulo

1. En el editor del capítulo, pon el cursor donde debe ir la imagen.
2. Pulsa **Insertar**, elige **Imagen** y selecciona el archivo.
3. Escribe el texto alternativo (obligatorio): una descripción corta para quienes no pueden verla.

## Qué se permite

- Lugares, cosas, dibujos y diseños.
- Nunca la imagen de una persona real.
- Solo imágenes que hiciste tú o que tienes derecho a usar.

## Cuando una imagen no respeta las normas

Pulsa **Denunciar** y una persona del equipo de moderación mira la imagen el mismo día. Una imagen que no respeta las normas se oculta o se retira, y a la persona que la subió se le explica por qué.$w$),
  ('how-to-delete-account', $w$Eliminar la cuenta$w$, 'Cómo se hace', false,
   $w$Elimina la cuenta cuando quieras, en el sitio web.

## Antes de empezar

Si quieres conservarlos, [descarga antes los datos y las historias](/help/how-to-download-data). Las historias, los capítulos, los borradores, los comentarios y los mensajes se eliminan con la cuenta.

## Eliminarla

1. Abre [Configuración](/settings#delete-account) y busca **Eliminar la cuenta**.
2. Pulsa **Eliminar la cuenta**.
3. **Vuelve a iniciar sesión para confirmar**, así nadie más puede hacerlo en un dispositivo con la sesión abierta.
4. Escribe el nombre de usuario para confirmar.
5. Pulsa **Eliminar en 14 días**.

La cuenta se cierra de inmediato y nadie puede ver el perfil. La eliminamos definitivamente 14 días después.

## ¿Cambiaste de idea?

Inicia sesión dentro de esos 14 días y elige **Conservar la cuenta**. Después, la cuenta no se puede recuperar.

Los mensajes de los foros quedan como “Cuenta eliminada” para que las conversaciones se sigan entendiendo. Si también quieres que desaparezca alguno, elimínalo antes.$w$),
  ('how-to-download-data', $w$Descargar los datos y las historias$w$, 'Cómo se hace', false,
   $w$Llévate todo contigo cuando quieras.

## Descargar todo

1. Abre [Configuración](/settings#download-my-data) y busca **Descargar los datos**.
2. Pulsa **Pedir los datos** y deja la pestaña abierta. Una notificación te dice cuándo está listo el archivo.
3. Pulsa **Descargar el ZIP** con la sesión iniciada.

El ZIP contiene cada historia en Word y en PDF, además de un archivo de datos (JSON) que otras aplicaciones pueden leer: capítulos y borradores, comentarios, los mensajes que enviaste, las estanterías de la biblioteca, la cuenta y la configuración.

## Descargar una historia

En **Descargar las historias**, en [Configuración](/settings#download-my-stories), elige una historia, luego **Word**, **PDF** o **Ambos**, y pulsa **Obtener los archivos**. Las historias terminadas también se pueden convertir en un EPUB para lectores electrónicos.

El enlace de descarga funciona durante siete días, solo con la sesión iniciada. Haz una copia nueva cuando quieras.$w$),
  ('how-to-follow-writers', $w$Seguir a quienes escriben y seguir historias$w$, 'Cómo se hace', false,
   $w$Sigue a alguien que escribe o una historia para enterarte de los capítulos nuevos.

## Seguir a alguien que escribe

1. Abre su perfil desde su nombre en una historia o en un comentario.
2. Pulsa **Seguir**. El botón dice ahora **Siguiendo**.
3. Desde entonces, cada capítulo nuevo te llega como notificación. Pulsa **Siguiendo** otra vez para dejar de seguir.

## Seguir una historia

1. Abre la página de la historia.
2. Pulsa **Seguir la historia** para enterarte solo de los capítulos nuevos de esa historia.

## Notificaciones

Los capítulos nuevos aparecen en la **Bandeja de entrada**. Elige cuáles llegan también por correo en **Notificaciones**, en [Configuración](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Foros y espacios$w$, 'Cómo se hace', false,
   $w$Los foros son para hablar de escritura y de lectura. Los espacios son grupos más pequeños que crean los miembros.

## Empezar un hilo

1. Abre **Comunidad** en la barra superior, luego **Foros**, y elige un foro.
2. Elige **Hilo nuevo**, ponle un título y escribe el primer mensaje.
3. Pulsa **Publicar el hilo**.

Contesta en un hilo con **Responder**, al final.

## Unirse a un espacio

Abre un espacio y pulsa **Unirse al espacio**. En algunos se entra al momento; en otros decide quien dirige el espacio.

## Crear un espacio

1. Abre **Comunidad**, luego **Espacios**, y elige **Crear un espacio**.
2. Ponle un nombre, una descripción y, si quieres, normas. Elige quién puede leer, quién puede publicar y cómo se entra.
3. Pulsa **Crear el espacio**. Como lo diriges tú, elige a quienes te ayudan a moderar.

Los espacios separan los grupos de edad: en un espacio creado por alguien menor de 16 años solo entran menores de 16, y en uno creado por alguien de 16 o más solo entran personas de 16 o más.$w$),
  ('how-to-log-in', $w$Iniciar sesión y recuperar el acceso a una cuenta$w$, 'Cómo se hace', false,
   $w$Hay varias formas de entrar, así que perder la contraseña nunca significa perder la cuenta.

## Iniciar sesión sin contraseña

1. Abre [Iniciar sesión](/sign-in) y escribe el correo electrónico de la cuenta.
2. Pulsa **Enviarme un enlace** o **Enviarme un código**.
3. Abre el enlace o escribe el código de 6 dígitos. Los dos duran una hora.

¿No llegó nada? Mira en spam o en promociones y luego envíalo otra vez.

## Restablecer la contraseña

1. En la página para iniciar sesión, pulsa **¿Olvidaste la contraseña?**
2. Escribe el correo electrónico y pulsa **Enviar el enlace**.
3. Abre el enlace y elige una contraseña nueva. El enlace funciona una vez, durante una hora.

Una contraseña nueva cierra la sesión en todos los demás dispositivos.

## Iniciar sesión con Google, Microsoft o Discord

Pulsa el botón con ese nombre en la página para iniciar sesión. Para conectar uno a una cuenta, abre [Configuración](/settings#ways-to-log-in) y busca **Formas de iniciar sesión**.

## Usar una llave de acceso

Una llave de acceso abre la cuenta con la huella, la cara o el PIN del dispositivo. Agrega una en **Formas de iniciar sesión** con **Agregar una llave de acceso**. La próxima vez, pulsa **Usar una llave de acceso**.

## Demasiados intentos fallidos

El inicio de sesión se pausa unos minutos. La página dice cuándo volver a intentarlo. Restablecer la contraseña funciona de inmediato.

## Otra persona entró en la cuenta

Abre **Dispositivos con la sesión iniciada** en [Configuración](/settings#account), cierra la sesión del dispositivo que no conoces y cambia la contraseña.

¿Todavía no puedes entrar? [Escríbenos](/contact).$w$),
  ('how-to-messages', $w$Mensajes$w$, 'Cómo se hace', false,
   $w$Los mensajes privados son entre dos personas. El equipo de moderación solo los lee cuando una de las dos denuncia un mensaje.

## Empezar un chat

1. Abre la **Bandeja de entrada** y pulsa **Chat nuevo**.
2. Elige a alguien de la lista. Muestra a las personas que sigues y que pueden recibir mensajes.
3. Para escribirle a cualquier otra persona, abre su perfil y pulsa **Mensaje**.

## Solicitudes de mensaje

El primer mensaje de alguien a quien no sigues llega a **Solicitudes**. Esa persona no puede enviar más hasta que pulses **Aceptar la solicitud**. **Eliminar la solicitud** la quita sin avisar. **No, gracias** envía una respuesta corta y amable, y esa persona no puede volver a pedirlo durante 30 días.

## Quién puede escribirte

Elígelo en **Quién puede escribirte**, en [Configuración](/settings#messages). Para los adultos, al principio está en **Cualquiera**, y para los miembros menores de 18 años, en **Las personas que sigues**.

- Los adultos nunca pueden enviar mensajes a menores de 16 años.
- Con 16 o 17 años, los mensajes de adultos están desactivados a menos que los actives.

## ¿Algo va mal?

Abre **Más** en el chat para bloquear o denunciar. Mira [Bloquear a alguien](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Clasificaciones y avisos$w$, 'Cómo se hace', false,
   $w$La clasificación dice para quién es una historia. Nadie ve una historia clasificada por encima de su edad.

## Las tres clasificaciones

- **Todo público**: para cualquiera con la edad para registrarse, y sirve para la clase. Puede incluir violencia y peligro leves, algunas groserías, romance sin detalles sexuales, temas tristes o de miedo.
- **Jóvenes adultos**: para lectores de 16 años o más. Puede incluir groserías fuertes, violencia más intensa, sexo mencionado pero no descrito, drogas y alcohol. También puede incluir la autolesión tratada con cuidado, con un aviso de contenido donde haga falta.
- **Adultos**: para lectores de 18 años o más. Puede incluir sexo explícito entre adultos, violencia gráfica y el género Erótica, que siempre lleva la clasificación Adultos.

Quienes escriben con menos de 16 años solo pueden elegir Todo público. Quienes escriben con menos de 18 años pueden elegir Todo público o Jóvenes adultos.

## Elegir la clasificación

1. Al empezar una historia, o después en **Configuración de la historia**, busca **Avisos**.
2. Elige la **Clasificación**.
3. Para Jóvenes adultos y Adultos, marca todos los motivos que correspondan, por ejemplo lenguaje fuerte o temas oscuros. Los lectores ven los motivos antes de empezar.

## Los otros avisos

- **Fan fiction** y **Parodia**, cuando la historia parte de la obra de otra persona.
- **Trata sobre abuso o coacción**: necesita una clasificación Jóvenes adultos o Adultos y un aviso de contenido.
- **Aviso de contenido**: unas palabras tuyas sobre lo que hay en la historia.
- **¿Usaste IA?**: di si la IA ayudó y cómo.

Si alguien del equipo de moderación cree que una clasificación no es correcta, puede cambiarla y te dice por qué. Nunca cambia las palabras de la historia.$w$),
  ('how-to-reading-settings', $w$Configuración de lectura$w$, 'Cómo se hace', false,
   $w$Haz que los capítulos cansen menos la vista. Lo que elijas vale para todos los capítulos, en todos los dispositivos.

## Cambiarla

1. Abre cualquier capítulo.
2. Pulsa **Configuración de lectura** (el botón **Aa**).
3. Cambia lo que quieras. El capítulo se actualiza al momento y los cambios se guardan solos.

## Qué puedes cambiar

- **Tipo de letra**: Literata, Inter, OpenDyslexic o Atkinson.
- **Tamaño del texto**: más grande o más pequeño, o **Usar el tamaño del dispositivo**.
- **Interlineado**: Compacto, Normal o Amplio.
- **Ancho de línea**: Estrecho, Medio o Ancho.
- **Papel**: Blanco, Sepia, Gris o Negro. **Noche según la hora** pasa a noche entre dos horas que tú eliges.
- **Tiempo restante**: muestra los minutos que quedan del capítulo, en la barra o en la página.
- **Regla de lectura**: una franja que sigue la línea que estás leyendo.

El botón de día y noche del pie de página cambia el resto del sitio.$w$),
  ('how-to-report-something', $w$Denunciar algo$w$, 'Cómo se hace', false,
   $w$Denuncia cualquier cosa que no respete las normas o la ley. Una persona del equipo de moderación lee cada denuncia.

## Denunciar desde la aplicación

1. Busca el botón **Denunciar** junto a la historia, el capítulo, el comentario, el perfil, la imagen, el mensaje privado, el hilo, el mensaje del foro o el espacio.
2. En **¿Por qué?**, elige el motivo que mejor encaje.
3. Agrega unas palabras en **¿Algo más? (opcional)** si ayudan.
4. Pulsa **Enviar la denuncia**.

A la persona que denuncias no se le dice quién la denunció.

## Sin una cuenta

Cualquiera puede usar el [formulario público de denuncia](/report). Las autoridades envían las órdenes de retirada con el mismo formulario.

## Qué pasa después

Una persona del equipo de moderación decide y te lo cuenta. Sigue cada denuncia en [Denuncias y decisiones](/my-reports). [Denuncias y seguridad](/help/reporting-and-safety) explica las decisiones y las reclamaciones.

¿Estás en peligro ahora mismo? Llama al número de emergencias local. En la UE es el 112.$w$),
  ('how-to-run-class-competitions', $w$Concursos de la clase, puntos y diplomas$w$, 'Cómo se hace', false,
   $w$Estas herramientas funcionan dentro de un [espacio de clase](/help/how-to-class-space). Solo la persona docente de la clase las activa y las dirige.

## Organizar un concurso

1. En la configuración de la clase, indica el **Grado escolar**.
2. En la página de la clase, pulsa **Empezar un concurso de la clase**.
3. Ponle un nombre, fechas y entre 1 y 6 criterios, y pulsa **Abrir el concurso**.
4. Cuando termine, pulsa **Evaluar los textos** y puntúa cada uno.
5. Elige un Primer premio y los Finalistas que quieras, y pulsa **Publicar los resultados**. Después, los resultados no se pueden cambiar.

Siempre es la persona docente quien elige el Primer premio. La aplicación nunca lo hace. Antes del 8.º grado escolar no hay Primer premio ni Finalistas, y cada estudiante que entra es Participante.

## Entrar en un concurso como estudiante

Abre la página de la clase y pulsa **Participar en el concurso**. Participar es opcional, y puedes salirte hasta que se cierre. Los criterios están en la misma tarjeta desde el principio.

## Dar puntos de clase

Los puntos de clase están desactivados hasta que la persona docente los activa. Cada estudiante recibe entonces puntos cada semana para dárselos a capítulos de otros estudiantes de la clase.

1. Lee hasta el final el capítulo de alguien de la clase.
2. Elige los puntos, agrega una nota corta si quieres y pulsa **Dar puntos**.

Quien escribió el capítulo ve los puntos y la nota, nunca quién los dio. Solo la persona docente ve los totales, y no hay ranking. Los puntos que no se dan antes del domingo a las 23:59, hora de Rumania, se pierden.

## Firmar los diplomas

Cuando los resultados estén publicados, pulsa **Dar los diplomas**, revisa la lista y pulsa **Aprobar y firmar**. El nombre de la persona docente se imprime en cada uno.

Los diplomas llevan el seudónimo, o el nombre de usuario cuando no hay seudónimo. Para copias en papel con nombres reales, usa **Exportar con nombres reales**. Los nombres van solo en los PDF, y nunca los guardamos.

## Encontrar o comprobar un diploma

Los estudiantes encuentran los suyos en [Configuración](/settings), en **Diplomas**. Cada diploma muestra una dirección web y un código. Cualquiera puede abrir la dirección y escribir el código para ver si el diploma es auténtico.$w$),
  ('how-to-schedule-chapters', $w$Programar capítulos$w$, 'Cómo se hace', false,
   $w$Escribe con antelación y deja que los capítulos se publiquen solos, el día y a la hora que elijas.

## Programar un capítulo

1. Abre el capítulo en el editor.
2. Pulsa **Publicar el capítulo**. En **Cuándo publicar**, elige **Más tarde**.
3. Elige la fecha y la hora. La hora es la de este dispositivo, y el capítulo se publica como mucho 5 minutos después.
4. Pulsa **Programar el capítulo**.

**Administrar los capítulos** lo muestra como **Programado**, con la hora a la que se publica. Puedes programar hasta con un año de antelación.

## Cambiarlo o cancelarlo

Abre el capítulo, elige otra hora y prográmalo de nuevo, o pulsa **Cancelar la programación** para dejarlo como borrador.

## Cambiar el orden

En **Administrar los capítulos**, arrastra un capítulo por su tirador o pulsa **Antes** o **Después**. Los números de los capítulos siguen el orden. Al mover un capítulo publicado te preguntamos primero, porque los lectores ven los números nuevos al momento.$w$),
  ('how-to-start-a-story', $w$Empezar una historia y publicar un capítulo$w$, 'Cómo se hace', false,
   $w$Una historia empieza como un borrador privado, oculto hasta que se publica un capítulo.

## Empezar la historia

1. Abre [Escribir](/write) y elige **Historia nueva**. El formulario tiene pasos cortos, y **Siguiente** abre el próximo.
2. Ponle un título y una sinopsis: unas líneas que los lectores ven antes de abrirla.
3. Elige el idioma de la historia, una categoría y unas pocas etiquetas.
4. Elige una clasificación. [Clasificaciones y avisos](/help/how-to-ratings-and-labels) explica cada una.
5. Elige una portada o deja la automática. En [Portadas e imágenes](/help/how-to-covers-and-pictures) están las opciones.
6. Elige quién puede leerla: **Pública**, **Solo con enlace** (solo las personas que tienen el enlace) o **Privada**.
7. Pulsa **Crear y escribir el capítulo uno**.

## Escribir y publicar el capítulo uno

1. Escribe el capítulo. El borrador se guarda mientras escribes; espera a ver “Guardado” antes de salir.
2. Pulsa **Publicar el capítulo**, deja **Ahora** y confirma.
3. Los lectores ya pueden ver una historia pública. Tus seguidores reciben una notificación si **Avisar a los seguidores** está activado.

## Agregar más capítulos

En [Escribir](/write), abre **Administrar los capítulos** de la historia y elige **Capítulo nuevo**. Para publicar más tarde, mira [Programar capítulos](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Planear una historia con Story Atlas$w$, 'Cómo se hace', false,
   $w$Story Atlas guarda el plan de cada historia junto a sus capítulos. Solo lo ves tú.

## Abrirlo

1. Abre [Escribir](/write).
2. Pulsa **Story Atlas** arriba y elige la historia.
3. Elige una sección de la lista y empieza a rellenarla. Se guarda mientras escribes.

## Las secciones

- **De un vistazo**: de qué trata la historia, cuánto debería medir y por dónde vas.
- **Personajes**: todas las personas de la historia, con notas e imágenes.
- **Relaciones**: qué une a los personajes, como lista, mapa o árbol genealógico. Agrega una en un personaje y aparece en los dos.
- **Mundo de la historia**: lugares, objetos, grupos y reglas.
- **Trama**: el plan de los capítulos, en orden.
- **Ideas**: notas para retomar más adelante.
- **Promoción**: la presentación, un texto para la contraportada y notas para el lanzamiento.
- **Lectores**: lo que pueden ver los lectores.

El plan es privado hasta que se activa una parte en **Lectores**; esa parte aparece entonces con la historia publicada. El plan de una historia va incluido cuando [descargas tus datos](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Guardar historias en la biblioteca$w$, 'Cómo se hace', false,
   $w$La biblioteca guarda las historias que lees y el punto donde te quedaste.

## Guardar una historia

1. Abre la página de la historia y pulsa **Agregar a la biblioteca**.
2. En **Biblioteca**, elige **Por leer**.

El botón dice ahora **En la biblioteca**.

## Encontrarla de nuevo

Abre **Biblioteca** en la barra superior. Tiene cuatro pestañas:

- **Estanterías**: las que creas tú.
- **Listas de lectura**: las historias ordenadas en **Leyendo**, **Por leer** y **Leídas**.
- **Siguiendo**: las personas, las historias, los géneros y las etiquetas que sigues.
- **Historial**: las historias que empezaste. Pulsa **Continuar** para seguir desde el mismo punto.

Una historia que abres pasa sola a **Leyendo**. Una que lees hasta el final pasa a **Leídas**.

## Crear una estantería

Una estantería reúne historias que van juntas.

1. En la página de una historia, pulsa **Agregar a la biblioteca** y luego **Estantería nueva**.
2. Escribe un nombre y pulsa **Crear la estantería**. La historia queda en ella.

Para agregar otra historia, abre su página, pulsa el mismo botón y elige la estantería.

## Elegir quién ve una estantería

Una estantería nueva es privada. Ábrela y busca **Quién la ve**. **Solo tú** la mantiene privada. **Cualquiera con el enlace** muestra su nombre, sus historias y tu nombre de usuario, y la incluye en tu perfil.

Las estanterías son privadas hasta los 18 años. Desde los 18, eliges cuáles ven otras personas.

## Cambiar el nombre de una estantería o eliminarla

Abre la estantería y pulsa **Cambiar el nombre** o **Eliminar la estantería**. Al eliminarla no se eliminan las historias.

## Poner un objetivo de lectura

En **Estanterías**, pulsa **Poner un objetivo** y elige cuántas historias leer cada mes. Una historia cuenta cuando llega a **Leídas**. Solo tú ves el objetivo.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Escribir poemas, obras de teatro y traducciones$w$, 'Cómo se hace', false,
   $w$Cada capítulo tiene un formato. Decide cómo ven el texto los lectores.

## Elegir el formato

Abre un capítulo en el editor. En **Formato del texto**, elige **Prosa**, **Teatro** o **Poema**.

## Escribir un poema

- Pulsa Enter para un verso nuevo y dos veces Enter para una estrofa nueva.
- Pulsa Tab para sangrar un verso.
- En **Este poema**, elige izquierda o centro y activa **Números de verso** si los lectores los necesitan.

Elige la categoría **Poesía** al empezar una historia y se convierte en un libro de poemas. Un poema puede tener una clasificación más alta que el libro, nunca más baja.

## Escribir una obra de teatro

1. Escribe el nombre de un personaje y pulsa Enter. La línea siguiente es lo que dice.
2. Pulsa Enter otra vez para el siguiente nombre.
3. Empieza una línea con ( para una acotación.

En **Personajes**, pulsa **Agregar a los personajes** para hacer la lista. Los lectores la ven en la página de la historia.

## Traducir una historia

Solo quien la escribió puede agregar una traducción. Para traducir hace falta una tableta o una computadora, porque el original aparece al lado de la traducción.

1. Abre la configuración de la historia y busca **Idiomas y clase**. Pulsa **Administrar los idiomas**.
2. En **Agregar un idioma**, elige el idioma, escribe el título y pulsa **Agregar el idioma**.
3. Pulsa **Traducir** junto a un capítulo y escribe.
4. Pulsa **Publicar en** y el idioma. El capítulo original tiene que estar publicado antes.

Los lectores cambian de idioma desde cualquier capítulo. Los me gusta y las lecturas de todos los idiomas se suman en una sola historia. Un capítulo sin traducción lleva al original.$w$),
  ('inbox-and-notifications', $w$Usar la bandeja de entrada y elegir las notificaciones$w$, 'Cómo se hace', false,
   $w$La bandeja de entrada reúne los chats y los avisos en un solo lugar. Un número junto a **Bandeja de entrada**, en la barra superior, dice cuántos hay nuevos.

## Encontrar lo que necesitas

- **Todo**: los chats y los avisos juntos.
- **Mensajes**: los chats privados.
- **Notificaciones**: respuestas, comentarios, capítulos nuevos, seguidores nuevos y decisiones del equipo de moderación.
- **Solicitudes**: los primeros mensajes de personas a las que no sigues.

En **Notificaciones**, pulsa **Marcar todo como leído** cuando los hayas visto.

## Responder a un comentario

Abre el aviso, escribe debajo y pulsa **Responder**. La respuesta va al capítulo, donde la ven otros lectores. No es un mensaje privado.

## Contestar a una solicitud

Pulsa **Aceptar**, **Rechazar** o **Bloquear**. A la persona que rechazas no se le avisa.

## Elegir qué correos recibir

Abre [Configuración](/settings#notifications) y busca **Notificaciones**. Para cada tipo, elige **Al momento**, **Resumen diario** o **Desactivado**. El resumen diario es un solo correo cada mañana, solo cuando pasó algo. Desactivar un correo no desactiva el aviso en la bandeja de entrada.

Los correos sobre la cuenta, la seguridad y los cambios legales se envían siempre.

## Correos sobre mensajes

En [Configuración](/settings#messages), abre **Privacidad y seguridad** y busca **Correos sobre mensajes**. Estos correos dicen quién escribió, nunca qué escribió.

Las horas de silencio los retienen hasta la mañana. Para los menores de 18 años, las horas de silencio están siempre activadas y van de las 22:00 a las 7:00, hora de Rumania.$w$),
  ('join-as-a-teenager', $w$Registrarse en la adolescencia$w$, 'Para empezar', true,
   $w$Los miembros que no llegan a la edad de consentimiento para el uso de sus datos en su país necesitan que su madre, padre o tutor legal esté de acuerdo antes de poder publicar. En Rumania, la edad es de 16 años. “Edades por país”, en las [Condiciones de uso](/legal/terms), indica las demás.

## Por qué pedimos la fecha de nacimiento

Decide qué historias ves y qué protecciones están activadas. Ningún otro miembro la ve. Tiene que ser verdadera. Si tenemos dudas, primero pedimos una prueba. Una fecha falsa lleva al cierre de la cuenta.

## Pedírselo a tu madre, padre o tutor legal

1. Escribe su correo electrónico y pulsa **Enviar el correo**.
2. Esa persona abre el enlace y responde.
3. Cuando dice que sí, ya puedes publicar, comentar, participar en los foros y enviar mensajes.

Puedes leer mientras esperas. La cuenta y sus datos se eliminan si dice que no o si no responde en 14 días. Puede retirar su consentimiento en cualquier momento, y entonces en la cuenta solo se puede leer.

## La verificación de edad en el Reino Unido, Australia y Brasil

Allí la ley pide una verificación de edad. Didit estima la edad a partir de una selfie, y nosotros nunca recibimos la foto. Hasta que se supera la verificación, solo puedes leer. Sin una verificación superada ni una prueba de edad, la cuenta se elimina a los 14 días.

## Cuando la verificación no coincide

Nunca cerramos una cuenta solo por la estimación de la selfie. Pulsa **Enviar la prueba** y envía un documento que muestre la fecha de nacimiento. Muestra el documento entero, sin tapar nada. ¿No tienes documento de identidad? Tu madre, padre o tutor legal puede enviar el suyo junto con el certificado de nacimiento. Una persona lo revisa, normalmente en 2 días hábiles. El archivo se elimina después de la decisión, en 30 días como máximo.

## La fecha de nacimiento está mal

[Escríbenos](/contact). Los miembros no pueden cambiarla por su cuenta. La corregimos cuando tenemos la seguridad de que la nueva fecha es correcta.

## Protecciones para menores de 18 años

- Los adultos nunca pueden enviar mensajes a menores de 16 años.
- Con 16 o 17 años, los mensajes de adultos están desactivados a menos que los actives.
- Las historias clasificadas por encima de tu edad quedan ocultas.
- Solo los miembros de 18 años o más pueden publicar historias clasificadas para Adultos.$w$),
  ('night-mode-and-contrast', $w$Modo noche, contraste alto y menos movimiento$w$, 'Cómo se hace', false,
   $w$Estas opciones cambian el aspecto de todo el sitio. Se guardan en la cuenta, así que te acompañan en todos los dispositivos.

## Activar el modo noche

Pulsa **Noche** en el pie de página. El mismo botón dice **Día** cuando quieres volver.

Para más opciones, abre [Configuración](/settings#reading) y luego **Lectura y aspecto**. En **Modo**, elige **Claro**, **Noche** o **Como el dispositivo**.

## Hacer que el texto se vea mejor

En el mismo lugar, activa **Contraste alto**. Las páginas pasan a ser blancas, o negras de noche, con el texto y los bordes más oscuros de día.

## Detener las animaciones

Activa **Menos movimiento**. Las animaciones se detienen y las páginas cambian al instante.

## Si una opción se queda activada

El teléfono o la computadora ya pide más contraste o menos movimiento, y el sitio lo respeta. Para cambiarlo, usa los ajustes del dispositivo.

Para cambiar la letra y el tamaño del texto en los capítulos, mira [Configuración de lectura](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Los planes y Pro gratis$w$, 'Cómo se hace', false,
   $w$Hay tres planes: Gratis, Pro y Premium. Los pagos todavía no han empezado, así que todos los miembros usan gratis las funciones de Premium.

## Ver el plan de una cuenta

Abre [Configuración](/settings#plan) y busca **Plan**. Dice qué plan es, por qué lo tiene la cuenta y en qué fecha termina.

## Quién recibe Pro gratis

- Quienes se registran con una invitación reciben Pro gratis durante 24 meses.
- Todas las personas que se registran a más tardar el 31 de enero de 2027 lo reciben gratis durante 12 meses.

Pro se agrega cuando se crea la cuenta, así que no hay que escribir ningún código.

## Comparar los planes

La [página de los planes](/c/plans) muestra qué incluye cada plan.

## Qué pasa con lo que ya escribiste

Las historias y los planes de historia escritos hasta ahora se conservan y se pueden seguir editando, aunque superen un límite del plan Gratis.$w$),
  ('reporting-and-safety', $w$Denuncias y seguridad$w$, 'Seguridad', true,
   $w$## Denunciar algo

Cada historia, capítulo, comentario y perfil tiene un botón **Denunciar**. Elige qué está mal, agrega unas palabras si quieres y envíala. Una persona de nuestro equipo de moderación lee cada denuncia.

También puedes [denunciar algo sin una cuenta](/report). Las autoridades envían las órdenes de retirada con el mismo formulario.

## Qué pasa después

Una persona del equipo de moderación decide qué pasa y te dice por qué. Si ocultamos o retiramos algo, la persona que lo publicó recibe una declaración de motivos y puede reclamar. Puedes seguir tus denuncias en [Denuncias y decisiones](/my-reports).

## Si estás en peligro

Si tú u otra persona está en peligro ahora mismo, llama al número de emergencias local. En la UE es el 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Sé amable$w$, 'Normas de la comunidad', true,
   $w$Cada historia de aquí la escribió una persona real. Di qué te funcionó y qué no, sobre el texto, nunca sobre quien lo escribió.

Nada de insultos, amenazas ni ataques en grupo. Si no se lo dirías a alguien a la cara, no lo publiques.$w$),
  ('rules-walkthrough-2-privacy', $w$No compartas datos personales$w$, 'Normas de la comunidad', true,
   $w$No compartas tu teléfono, tu correo electrónico, tu dirección ni tu escuela, y no le pidas a nadie los suyos.

Si alguien te pide seguir el chat en otro sitio o verse en persona, cuéntaselo a una persona adulta de confianza y denúncialo.$w$),
  ('rules-walkthrough-3-ratings', $w$Las clasificaciones ponen cada historia en su lugar$w$, 'Normas de la comunidad', true,
   $w$Cada historia tiene una clasificación: Todo público, Jóvenes adultos o Adultos. Solo ves historias clasificadas para tu edad.

Cuando escribas, elige la clasificación que corresponda. Si la de una historia te parece incorrecta, denúnciala.$w$),
  ('rules-walkthrough-4-report', $w$Denuncia o bloquea cuando algo no esté bien$w$, 'Normas de la comunidad', true,
   $w$Cada historia, comentario, mensaje del foro, mensaje privado y perfil tiene **Denunciar**. El equipo de moderación lee cada denuncia, y a la persona que denuncias no se le dice quién la envió.

**Bloquear** significa que ninguna de las dos personas ve las historias de la otra, y que la persona bloqueada no puede encontrar tu perfil, seguirte ni enviarte mensajes. No recibe ningún aviso.$w$),
  ('warnings-limits-and-appeals', $w$Advertencias, límites y reclamaciones$w$, 'Seguridad', true,
   $w$Cuando algo no respeta las normas, una persona de nuestro equipo decide qué pasa. Te decimos por qué, y puedes reclamar. Solo esperamos cuando la ley nos lo pide, por ejemplo durante una investigación policial.

## Ver una decisión

Abre [Denuncias y decisiones](/my-reports). Cada decisión dice qué hicimos, por qué, de qué norma se trata y cómo lo encontramos.

## Qué efecto tiene una falta

Con la mayoría de las normas, normalmente primero advertimos. Cada incumplimiento es una falta, y se queda en la cuenta durante 12 meses.

1. **Primera falta**: una advertencia, y te explicamos qué cambiar.
2. **Segunda falta**: una advertencia y un límite de 7 días, por ejemplo sin comentarios ni mensajes.
3. **Tercera falta**: una advertencia y una suspensión de 30 días. Todavía puedes iniciar sesión, leer, reclamar y descargar tus datos. No puedes publicar, comentar ni enviar mensajes.
4. Después de tres faltas, el siguiente incumplimiento cierra la cuenta. No puedes abrir otra mientras dure la expulsión.

Un incumplimiento grave puede saltarse pasos.

## Cuándo se cierra una cuenta de inmediato

Cualquier incumplimiento puede cerrar una cuenta sin advertencia. Incumplir la ley o las normas de seguridad la cierra siempre. Por ejemplo: hacer daño a un menor, amenazas reales, una fecha de nacimiento falsa o saltarse una verificación de edad. Las [Normas de la comunidad](/legal/guidelines) tienen la lista completa.

## Reclamar contra una decisión

Reclamar es gratis. Tienes seis meses desde la decisión.

1. Abre [Denuncias y decisiones](/my-reports) y busca la decisión.
2. Pulsa **Reclamar contra la decisión**.
3. Escribe por qué la decisión es incorrecta y pulsa **Enviar la reclamación**.

Cuando es posible, la revisa otra persona del equipo de moderación. Te escribimos con el resultado y los motivos. Si nos equivocamos, anulamos la decisión de inmediato.

Si no puedes iniciar sesión, [escríbenos](/contact).

Si denunciaste algo y no estás de acuerdo con nuestra respuesta, también puedes reclamar. [Escríbenos](/contact) en un plazo de seis meses.

## Lo que nunca hacemos

Nuestro equipo nunca edita tus palabras y nunca escribe un título nuevo por ti.$w$),
  ('writers-rights', $w$Los derechos de quienes escriben$w$, 'Derechos', false,
   $w$Las historias son de las personas que las escriben. Las [Condiciones de uso](/legal/terms) lo dicen completo; aquí tienes las respuestas cortas.

## ¿De quién es lo que escribo?

Tuyo. Conservas los derechos de autor de tus historias, poemas, ensayos, comentarios, mensajes e imágenes, y tus derechos morales: que se te nombre como tú elijas y que tu obra se mantenga íntegra.

## ¿Qué les permite hacer que publique aquí?

Solo mostrar la obra a los lectores, donde tú elijas. No podemos venderla, imprimirla, traducirla, usarla en nuestra publicidad fuera de la aplicación ni dársela a nadie más. Si alguna vez queremos hacerlo, te lo pedimos antes, por separado y por escrito. Hay una excepción: si alguien denuncia una historia y nuestro equipo de moderación no sabe leer su idioma, una máquina puede traducírsela, solo para decidir sobre la denuncia. No la usamos para entrenar IA y no dejamos que nadie más lo haga.

## ¿El equipo puede cambiar mis palabras?

No, ni siquiera si lo pides. Si una parte de una historia incumple la ley o las normas, el equipo de moderación puede ocultar la historia o quitar exactamente ese fragmento, dejando “[Retirado por el equipo de moderación]”, y te dice por qué. Puedes [reclamar contra la decisión](/help/reporting-and-safety).

## ¿Quién decide quién puede leer una historia?

Tú. En **Configuración de la historia**, elige **Pública**, **Solo con enlace** (solo las personas que tienen el enlace) o **Privada**.

## ¿Puedo llevarme mis historias?

Sí, en cualquier momento: [Descargar los datos y las historias](/help/how-to-download-data) te da cada historia en Word y en PDF.

## ¿Puedo eliminarlo todo?

Sí. [Elimina la cuenta](/help/how-to-delete-account) y las historias se van con ella.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'es',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$¿Qué es {{productName}}?$w$, 'home', false, 0,
   $w${{productName}} es un sitio gratuito para leer y escribir historias, poemas, obras de teatro y ensayos. Quienes escriben publican capítulo a capítulo y conservan los derechos de lo que escriben. Quienes leen comentan una línea, hablan en los foros y pueden leer {{classicsCount}} clásicos completos sin cuenta. Los docentes pueden abrir un espacio privado para una clase.$w$),
  ('is-it-free', $w$¿{{productName}} es gratis?$w$, 'both', false, 1,
   $w$Sí. Leer, escribir y comentar siguen siendo gratis. Si te registras a más tardar el 31 de enero de 2027, Pro es gratis durante 12 meses, o 24 con un enlace de invitación.$w$),
  ('who-owns-my-story', $w$¿De quién es una historia?$w$, 'both', false, 2,
   $w$La historia es de quien la escribe. Publicar en {{productName}} solo le da permiso a {{productName}} para mostrarla, y ese permiso termina cuando se elimina la historia. La misma historia también se puede publicar en cualquier otro lugar. [Condiciones de uso](/legal/terms)$w$),
  ('ai-training', $w$¿Se usan las historias para entrenar IA?$w$, 'both', true, 3,
   $w$No. {{productName}} nunca usa las historias para entrenar IA y nunca las vende. El sitio también les indica a los rastreadores de IA que no recopilen los capítulos, como dicen las Condiciones de uso. [Condiciones de uso](/legal/terms)$w$),
  ('who-can-join', $w$¿Quién puede registrarse?$w$, 'both', true, 4,
   $w$Cualquier persona con la edad suficiente en su país puede registrarse, y la edad cambia según el país. Algunos miembros más jóvenes también necesitan que su madre, padre o tutor legal esté de acuerdo. En el Reino Unido, Australia y Brasil hay además una verificación de edad.$w$),
  ('age-check', $w$¿Cómo comprueban la edad?$w$, 'both', true, 5,
   $w$Das tu fecha de nacimiento completa al registrarte. Una fecha falsa lleva al cierre de la cuenta. En el Reino Unido, Australia y Brasil hay además una verificación de edad.$w$),
  ('keeping-safe', $w$¿Cómo protegen a las personas?$w$, 'both', true, 6,
   $w$Una persona lee cada denuncia y explica la decisión. Las clasificaciones ocultan las historias que no son para la edad de quien lee. Los adultos nunca pueden enviar mensajes a menores de 16 años.$w$),
  ('how-do-ads-work', $w$¿Hay publicidad?$w$, 'both', false, 7,
   $w$Ahora no hay publicidad. Si vuelve, nunca será personalizada y nunca aparecerá en una historia ni en una clase.$w$),
  ('class-space', $w$¿Qué es un espacio de clase?$w$, 'both', false, 8,
   $w$Un espacio de clase es un espacio privado para una sola clase de la escuela. Los estudiantes entran con un código que les da su docente, y nadie de fuera de la clase puede verlo. Los espacios de clase nunca muestran publicidad.$w$),
  ('read-without-account', $w$¿Puedo leer sin una cuenta?$w$, 'both', false, 9,
   $w$Sí, en parte. Los clásicos se abren completos. Las demás historias muestran el comienzo de cada capítulo, y una cuenta gratis abre el resto. También suma comentarios, la opción de seguir a otras personas y una biblioteca.$w$),
  ('pro-and-premium', $w$¿Qué agregan Pro y Premium?$w$, 'both', false, 10,
   $w$Pro agrega más estanterías, un historial de versiones más largo y estadísticas más completas de cada historia. Premium no tiene publicidad ni límites. La lectura sin conexión llega con las aplicaciones. Hasta que empiecen los planes, todos los miembros tienen gratis todas las funciones de Premium.

[Ver los planes](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'es', $w${
  "lede": "Escribe y publica historias, poemas y ensayos en línea, capítulo a capítulo. Lee gratis lo que escriben los demás y miles de clásicos.",
  "stay": {
    "note": "Esta línea me hizo parar.",
    "cards": [
      {
        "body": "{{classicsCount}} clásicos, de Benito Pérez Galdós a Charles Dickens. Puedes leerlos sin cuenta.",
        "link": "Explorar los clásicos",
        "title": "Lee clásicos gratis"
      },
      {
        "body": "Espera lo inesperado: los lectores dejan opiniones que hacen un poco mejor tu mundo imaginario.",
        "link": "Cómo funcionan los comentarios",
        "title": "Opiniones sobre una sola línea"
      },
      {
        "body": "La clase aprende el oficio de escribir.",
        "link": "Para docentes",
        "title": "Hecho para las clases"
      }
    ],
    "answer": "¡Gracias! Fue la más difícil de escribir.",
    "heading": "Lo que tienes, gratis"
  },
  "steps": {
    "items": [
      {
        "body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.",
        "title": "Regístrate gratis"
      },
      {
        "body": "Encuentra historias a tu gusto.",
        "title": "Elige géneros"
      },
      {
        "body": "Lee uno o empieza uno. Publica cuando quieras.",
        "title": "Lee o escribe el capítulo uno"
      }
    ],
    "button": "Regístrate gratis",
    "heading": "Empieza en 3 pasos"
  },
  "search": {
    "title": "Lee y escribe historias y poemas en línea, gratis",
    "hidden": false,
    "description": "Lee gratis historias, poemas y clásicos en línea. Escribe una historia, publícala capítulo a capítulo y habla de ella con los lectores."
  },
  "closing": {
    "body": "No pasa nada si no sabes por dónde empezar. Las guías de escritura gratuitas muestran cómo empezar una historia, escribir diálogos, terminar un capítulo y preparar el texto para publicarlo.",
    "heading": "Toda historia empieza enredada.",
    "primaryButton": "Empezar a escribir",
    "secondaryButton": "Leer las guías de escritura"
  },
  "eyebrow": "",
  "heroNote": "Leer y escribir es gratis.",
  "factsLine": "Comentarios en cualquier línea · Las historias no entrenan IA · Registro gratis",
  "storyParts": {
    "lede": "Descubre lo que {{productName}} puede hacer.",
    "read": {
      "tab": "Leer",
      "body": "Lee donde quieras. Regístrate hoy y el marcapáginas te espera en la página correcta.",
      "link": "Empezar a leer",
      "heading": "Lee historias gratis en línea, capítulo a capítulo"
    },
    "write": {
      "tab": "Escribir",
      "body": "¿Tienes una historia guardada en las notas del teléfono? Ponle una portada y publica el capítulo uno. O comparte la receta secreta de tu abuela.",
      "link": "Ver cómo se escribe aquí",
      "button": "Guárdalo: regístrate gratis",
      "heading": "Escribe y comparte tus historias en línea"
    },
    "classes": {
      "tab": "Clases",
      "body": "Combinar lectura y escritura desarrolla la imaginación y el vocabulario. Un espacio para docentes de idiomas, talleres de escritura y escuelas.",
      "link": "Para docentes",
      "figure": "10",
      "points": [
        "Tareas",
        "Concursos",
        "Diplomas"
      ],
      "heading": "Un espacio privado de escritura para cada clase",
      "figureLabel": "puntos de clase por semana para los textos que destacan"
    },
    "heading": "Todo lo que una historia necesita",
    "together": {
      "tab": "Comunidad",
      "body": "Alégrale el día a alguien que escribe. Cuéntale qué te gustó y qué puede mejorar. En los foros, quienes escriben se dan opiniones y hablan de los textos que tienen entre manos.",
      "line": "La última carta era para ella.",
      "link": "Ver Comunidad",
      "note": "Esto no lo vi venir.",
      "answer": "¡Gracias! La reescribí cuatro veces.",
      "heading": "Dile lo que piensas a quien escribió tu historia favorita",
      "lineRest": "Las demás las había leído en orden, una cada noche, durante un año."
    }
  },
  "headlineFirst": "Lee más. Escribe más.",
  "primaryButton": "Empezar a escribir",
  "headlineSecond": "Coméntalo.",
  "secondaryButton": "Empezar a leer",
  "questionsHeading": "Antes de registrarte"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'es',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Guías de escritura',
   'Guías breves y prácticas para escribir historias, poemas y obras de teatro, cada una con un ejercicio para probar.'),
  ('start', 1, 'Primeros pasos',
   'Empezar una historia, encontrar una idea y seguir adelante.'),
  ('characters', 2, 'Personajes',
   'Personajes que importan a quien lee: qué quieren, qué se lo impide y qué podrían perder.'),
  ('scenes-and-structure', 3, 'Escenas y estructura',
   'Diálogos, mostrar y contar, y escenas que hacen avanzar la historia.'),
  ('serial-writing', 4, 'Escribir por entregas',
   'Capítulos que se leen hasta el final y cierres que invitan a leer el siguiente.'),
  ('poems-plays-non-fiction', 5, 'Poemas, teatro y no ficción',
   'Primeros poemas, obras de teatro e historias reales, cada cosa con su propia forma.'),
  ('edit-and-share', 6, 'Corregir y compartir',
   'Corregir el propio borrador, y dar y recibir comentarios que ayuden.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'es', given.name, given.description, given.posting_hint
from (values
  ('community', 'Comunidad', '',
   ''),
  ('writing-craft', 'El oficio de escribir', '',
   ''),
  ('reading', 'Lectura', '',
   ''),
  ('introductions', 'Presentaciones', 'Saluda y cuenta qué escribes',
   ''),
  ('first-chapters', 'Primeros capítulos', 'Comienzos y las primeras 1000 palabras de una historia',
   'En Primeros capítulos, publica como máximo 2000 palabras cada vez y di qué tipo de comentarios buscas.'),
  ('fantasy-and-sci-fi-openings', 'Comienzos de fantasía y ciencia ficción', '',
   ''),
  ('school-and-everyday-life', 'La escuela y la vida diaria', '',
   ''),
  ('long-reads', 'Textos largos (más de 3000 palabras)', '',
   ''),
  ('poetry-swaps', 'Intercambio de poemas', '',
   ''),
  ('feedback-swap', 'Intercambio de opiniones', 'Intercambien capítulos y dense opiniones sinceras',
   ''),
  ('worldbuilding', 'Creación de mundos', 'Mapas, sistemas de magia y lugares inventados',
   ''),
  ('language-help', 'Ayuda con el idioma', 'Gramática, tildes y otros signos, y escritura en rumano o inglés',
   ''),
  ('book-talk', 'Hablemos de libros', 'Qué lees y qué te parece',
   ''),
  ('school-reading-list', 'Lecturas de la escuela', 'Para hablar de los libros que hay que leer en clase',
   ''),
  ('contests', 'Concursos', 'Concursos de escritura, ideas para escribir y retos',
   ''),
  ('essays-and-true-stories', 'Ensayos e historias reales', '',
   ''),
  ('essays-and-opinion', 'Ensayos y opinión', 'Ensayos personales, textos de opinión y cómo construir un argumento',
   ''),
  ('true-stories-and-memoir', 'Historias reales y memorias', 'Escribir sobre la propia vida, la familia y los lugares que conoces',
   ''),
  ('help-and-ideas', 'Ayuda e ideas', 'Preguntas sobre la aplicación, avisos de errores e ideas para nuevas funciones',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'es'
);

/* ---------- 5. The offer banner ---------- */

-- The Spanish line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'es', $w$Regístrate antes del 1 de febrero de 2027: Pro gratis durante 12 meses.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'es'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the Spanish words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "{{productName}} es una casa gratis para historias, poemas, obras de teatro y no ficción. Aquí se publica capítulo a capítulo, los lectores siguen cada historia y hablan de ella, y los docentes abren un espacio privado para su clase. Te contamos quién lo hace, por qué existe y hacia dónde va.", "title": "Toda historia empieza", "button_label": "Seguir el hilo", "showcase_alt": "Historias de {{productName}}, mezcladas en cada visita", "title_accent": "enredada."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Libertad creativa | Historias, poemas, obras de teatro y ensayos, de cualquier género y en cualquier idioma. Escribe lo que solo tú escribirías, y conserva todos los derechos. | notebook | Foto: Nasim Keshmiri en Unsplash\nPrivacidad primero | Hecho en Europa, con privacidad europea. Sin anuncios que te rastreen, sin venta de datos, y las historias de los miembros nunca entrenan IA. | journal | Foto: Tamika Rybinski en Unsplash\nObsesión por el futuro | Hoy es la primera de siete etapas. Construimos para quien serás dentro de diez años, cuando sigas escribiendo, y para los lectores que todavía no te encontraron. | road | Foto: Rafael Peier en Unsplash", "vision": "Un mundo donde cualquiera pueda escribir, cualquiera pueda leer y quien escribe conserve lo que crea.", "heading": "Misión, visión y valores", "mission": "Reunir a quienes escriben y a quienes leen en un lugar donde cultivar juntos el arte de la literatura.", "vision_label": "Nuestra visión", "mission_label": "Nuestra misión"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Una persona lee cada mensaje y responde por correo.", "heading": "¿Preguntas o ideas?", "button_label": "Contáctanos"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Si podemos pronunciar Häagen-Dazs, se puede pronunciar {{productName}}. Mira qué significa. Es rumano.", "quote": "Toda historia empieza como un enredo de ideas; aquí se convierte en un hilo que alguien puede seguir.", "heading": "Qué hay detrás del nombre", "meanings": "Ovillo de lana | Un ghem es un ovillo pequeño de lana. Agrégale -otoc y se vuelve más pequeño y más suave. | yarn\nBolita de pelusa | Un {{productName}} es una bolita de pelusa, de esas que aparecen en un bolsillo. | fluff\nGato hecho un ovillo | Un gato dormido y enroscado, hecho un {{productName}}. | cat\nPapel arrugado | Una página que arrancas de un cuaderno, haces una bola y tiras. Mucho de lo que se escribe empieza con esa página. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Yo quería ser escritor o periodista. En los foros, gente desconocida leía mis capítulos, discutía sobre mis personajes y esperaba el siguiente. Para un adolescente en Rumania, era un mundo totalmente nuevo.\nAños después me senté a escribir mi propio libro y no encontré ningún lugar que lo hiciera todo: escribir, planear, encontrar lectores y hablar de los capítulos. Y conservar mis derechos, sin miedo a que alguien copiara lo que escribía. Por eso empecé a construir uno.\nConstruyo {{productName}} para aquel chico de 14 años y para cualquiera que tenga una historia perdida en alguna parte. Me gustaría que la gente abriera {{productName}} de camino al trabajo, en un descanso o mientras espera a que llegue su cita, en vez de perderse en malas noticias en el teléfono. Y que un día diga: aquí encontré mi voz.", "name": "Robert", "role": "Fundador", "quote": "Empecé a escribir a los 14 años. El lugar que me hizo sentir que era posible fue un foro de fan fiction de Harry Potter.", "photo_alt": "Robert, el fundador de {{productName}}, sonriendo, con lentes y un suéter rosa sobre un fondo verde."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "Vengamos de donde vengamos y creamos en lo que creamos, todos queremos que nos escuchen. Ven y comparte tus ideas con gente que te entiende.", "heading": "Conoce a Robert", "statement": "{{productName}} lo construye, lo dirige y es propiedad de una persona **migrante** y **LGBTQIA+**.", "fact_lines": "globe | Rumano, vive en Suecia desde hace seis años.\nheart | Abiertamente queer. Ha sido voluntario en CinemaQueer, el festival de cine queer de Estocolmo.\ncap | Estudió sociología (Coventry), antropología social (Estocolmo, con una tesis sobre mujeres rumanas que emigraron) y medios, democracia y derechos humanos (Linnaeus). Ahora estudia gestión de empresas en Estocolmo.\nchat | Trabajó en recursos humanos, cultura y comunicación interna en empresas globales, escribiendo para colegas de más de 30 países.\nlanguages | Habla rumano, inglés, francés y español. Está aprendiendo sueco.", "link_label": "Robert en LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "Cada año menos jóvenes leen por placer, y millones de personas nunca aprendieron a leer. La investigación señala un camino: la lectura y la escritura mejoran juntas. Por eso {{productName}} reúne las dos en un solo lugar. Escribe un capítulo, encuentra lectores y luego lee a quien escribe a tu lado.", "heading": "Por qué importa", "numbers": "28 | puntos perdidos en lectura en los países de la OCDE desde 2015, el nivel más bajo que ha medido PISA (OCDE, 2026).\n754 M | de adultos en el mundo no saben leer. Casi dos de cada tres son mujeres (Naciones Unidas, 2025).\n1 de cada 3 | jóvenes de 8 a 18 años del Reino Unido disfruta de la lectura, la cifra más baja en 20 años (National Literacy Trust, 2025).\n2 → 1 | Las clases que unen lectura y escritura mejoran las dos (Graham et al., 2018).", "sources": "OCDE, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nNaciones Unidas, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "{{productName}} apoya los Objetivos de Desarrollo Sostenible de las Naciones Unidas.", "goals": "4 | Educación de calidad | Las historias gratis, las guías y los espacios de clase privados ayudan a los jóvenes a leer más y a escribir mejor. **Metas 4.6 y 4.7:** alfabetización y aprendizaje para todos.\n5 | Igualdad de género | Casi dos de cada tres adultos que no saben leer son mujeres. Un lugar gratis para leer y escribir, moderado por personas, ayuda a cerrar esa brecha. **Meta 5.b:** tecnología que da poder a las mujeres.\n8 | Trabajo decente y crecimiento económico | Quienes escriben conservan todos los derechos de su obra, y las próximas etapas traen trabajo pagado para quienes escriben, editan y trabajan por su cuenta. **Meta 8.3:** creatividad y pequeñas empresas creativas.\n10 | Reducción de las desigualdades | Leer y escribir gratis, en cualquier idioma y desde cualquier país. Construido por un fundador migrante y queer, para gente a la que muchas veces se deja fuera. **Meta 10.2:** inclusión para todos.\n16 | Paz, justicia e instituciones sólidas | Libertad de expresión con personas que moderan, una redacción en camino y una biblioteca pública gratis al final del recorrido. **Meta 16.10:** acceso público a la información.", "intro": "Cinco de los Objetivos de Desarrollo Sostenible de las Naciones Unidas coinciden con lo que {{productName}} hace cada día. Así es como.", "heading": "Los objetivos de la ONU por los que trabajamos", "link_label": "Sobre los objetivos"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Mira dónde estamos, el camino recorrido y hacia dónde vamos.", "stops": "pen | A los 14 años | Un foro de fan fiction | Robert publica capítulos y gente desconocida los lee. Nace la idea de escribir junto a los lectores.\nbook | Años después | Un libro, y ningún lugar para hacerlo todo | La escritura, la planificación, los lectores y los derechos estaban repartidos entre demasiadas herramientas. Así que empieza a construir una.\npin | Etapa 1 · Ahora | La plataforma | Escritura, lectura, comentarios, foros, mensajes privados y espacios de clase, más {{classicsCount}} clásicos gratis junto a los textos nuevos. Abierta a quienes escriben en cualquier parte, hecha en Europa con privacidad europea. | now\nnews | Etapa 2 | La redacción | Los ensayos, la opinión y el periodismo tienen su propia sección, y quienes escriben envían boletines sin dar su correo personal.\nhands | Etapa 3 | Trabajo por encargo | Quienes editan, traducen o escriben para otros encuentran trabajo pagado, y los clientes pueden encargar guiones y obras de teatro. Un proveedor autorizado mueve el dinero.\nbuilding | Etapa 4 | Las editoriales | Las editoriales buscan nuevas voces y envían ofertas. Quien escribe elige, y siempre puede publicar en otro lugar.\nbookmark | Etapa 5 | Nuestro propio sello | Una editorial a la que se pueden presentar obras. Paga la edición, el diseño y la promoción de cada libro que acepta, y más adelante abre periódicos país por país.\ncap | Etapa 6 | El mundo académico | Preprints abiertos, un tablón de plazas de doctorado y revistas con su propia revisión por pares.\nlibrary | Etapa 7 | Una biblioteca gratis | Una organización aparte, sin fines de lucro, para una biblioteca digital gratis y abierta a cada niño en edad escolar, una escuela de lectura y, algún día, una universidad gratis.", "heading": "El camino hasta ahora y lo que viene", "end_when": "Después", "end_title": "Todavía sin escribir", "end_words": "Todavía no sabemos qué viene después de la biblioteca. Pero seguro que habrá algo, y tú puedes ayudar a que pase.", "here_label": "Estamos aquí"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | Los derechos son de quien escribe | Cada historia pertenece a la persona que la escribió. Publícala en otro lugar, descárgala o elimínala cuando quieras.\nno_ai | Las historias nunca entrenan IA | Las historias de los miembros nunca se usan para entrenar IA, y nunca se venden ni se entregan para eso.\neye_off | La publicidad nunca sigue a nadie | La publicidad nunca es personalizada, nunca está dentro de una historia ni en los espacios de clase.\nperson_check | Moderan personas, no bots | Una persona lee cada denuncia, decide qué pasa y dice por qué.", "heading": "Nuestras promesas"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "{{productName}} lo fundó Robert y lo hace un equipo pequeño e independiente. Las ideas y opiniones de los miembros van directo a lo que se construye después.\n{{productName}} todavía no gana dinero, así que cada ayuda cuenta. Aquí tienes cuatro formas de sumarte.", "ways": "pen | Escribe, lee y comparte | Publica un capítulo, comenta una línea que te encantó y envíale una historia a alguien. Cada lector que se queda hace posible la próxima etapa.\ncode | Presta un talento | Diseño, código, traducción, ilustración, marketing, moderación o derecho. Cuéntanos qué haces y cuántas horas tienes, y encontraremos cómo encajar.\nhands | Colabora con nosotros | Escuelas, bibliotecas, editoriales, grupos de escritura y organizaciones de alfabetización: organicen con nosotros un espacio de clase, un concurso o un programa de lectura.\ncoins | Financia la próxima etapa | Fundaciones, inversores ángeles y fondos de impacto a quienes les importa la lectura: nos gustaría mostrarles el plan de las siete etapas.", "heading": "Hecho por un equipo pequeño, con las ideas de los miembros", "button_label": "Escribir a {{contactEmail}}"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "Quiénes somos: una casa para escribir y leer", "description": "Un sitio web gratis para historias, poemas, obras de teatro y no ficción, donde los derechos son de quien escribe y moderan personas."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "Hoy {{productName}} es un sitio web. Después llegan las aplicaciones para teléfonos, tabletas y computadoras.", "title": "Las aplicaciones"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "La cuenta creada en el sitio web también funciona en las aplicaciones.", "title": "Una sola cuenta"}, {"body": "Todo lo que se escribe o se guarda en el sitio web está también en las aplicaciones.", "title": "Las mismas historias"}], "heading": "Qué esperar"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Lee y escribe en el navegador, desde hoy.", "heading": "Empieza en el sitio web", "button_label": "Empezar a leer"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Ponle nombre, elige un color y escribe las reglas. Se abre al momento.", "title": "Crea un club de lectura o un grupo de escritura en línea", "button_label": "Crear un espacio"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Un libro al mes, al ritmo de quien más se toma su tiempo.", "heading": "El club de la lectura sin prisa", "owner_name": "inkwolf", "space_rules": "Di por qué capítulo vas.\nNada de finales en el título.\n¿No terminaste el libro? Ven igual.", "thread_lines": "Lee esto primero: cómo funciona el club | inkwolf | pinned\nCapítulos 1 a 5: ¿de quién nos fiamos? | bookfox | última respuesta ayer\nYo sigo en el capítulo 2 | teo_ink | última respuesta hoy"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "Un club de lectura | Un libro, un hilo por capítulo y una regla para no contar el final. | list | Capítulos 1 a 5 ; Capítulos 6 a 10 | yellow\nUn grupo de escritura | Publica un capítulo, lee un capítulo, di algo útil. | message | ¿Quién lee el mío esta semana? ; El tuyo lo leo el domingo. | pink\nLos lectores de una historia | Quien la escribe abre un espacio para las personas que la siguen. | cover | El coro de la mina de sal | green\nAyuda para moderar | Elige quién modera y qué puede hacer cada persona. | checks | Responder a las solicitudes ; Retirar un mensaje | sky", "heading": "Clubes de lectura y grupos de escritura que caben en un espacio"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.", "title": "Regístrate gratis"}, {"body": "Con un nombre, un color y tres reglas basta.", "title": "Crea un espacio"}, {"body": "A esas dos personas que siempre dicen que sí.", "title": "Envía el enlace"}], "heading": "Empieza en 3 pasos"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Cualquiera puede leer un espacio para miembros de 16 años o más. Los miembros menores de 16 años tienen espacios aparte, y quien dirige cada uno elige quién lo lee.", "question": "¿Quién puede leer un espacio?"}, {"answer": "Lo decide quien dirige el espacio: se entra al momento o con solicitud, y esa persona elige quién puede publicar.", "question": "¿Quién puede entrar y publicar?"}, {"answer": "Sí. Todos los miembros pueden crear un espacio.", "question": "¿Es gratis?"}, {"answer": "Sí, a alguien que ya lo modere.", "question": "¿Puedo pasarle el espacio a otra persona?"}], "heading": "Antes de abrir la puerta"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Leer | Encontrar el próximo libro | /c/read\nComunidad | Ver cómo funcionan los comentarios | /c/together", "heading": "Más cosas para probar"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Crea un espacio y envía un enlace.", "heading": "Con dos personas ya hay grupo", "second_label": "Ver los foros"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Crea un club de lectura o un grupo de escritura en línea", "description": "Crea un espacio para un libro, una serie o un grupo de escritura. Elige quién entra y quién publica, pon las reglas y habla de las historias. Gratis."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Cambia las porciones aquí abajo. Las cantidades se ajustan solas.", "title": "Escribe un recetario en línea, receta a receta", "button_label": "Regístrate gratis", "member_button_label": "Empezar un recetario"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "La sopa de garbanzos de la abuela", "ingredients": "300 | g | garbanzos secos\n2 |  | cebollas\n2 |  | zanahorias\n2 | tbsp | concentrado de tomate\n2 | l | agua", "recipe_steps": "Dejar los garbanzos en agua fría toda la noche y escurrirlos.\nCubrirlos con agua limpia y hervirlos a fuego fuerte 10 minutos. Escurrirlos otra vez. | 10\nAgregar las verduras y el agua medida. Cocer a fuego lento hasta que los garbanzos estén tiernos. | 60\nIncorporar el concentrado de tomate y echar la sal al final."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "Letra grande y temporizadores, para leer desde el otro lado de la cocina.", "heading": "En la cocina, un paso a la vez", "recipe_steps": "Dejar los garbanzos en agua fría toda la noche y escurrirlos.\nCubrirlos con agua limpia y hervirlos a fuego fuerte 10 minutos. Escurrirlos otra vez. | 10\nAgregar las verduras y el agua medida. Cocer a fuego lento hasta que los garbanzos estén tiernos. | 60 | start\nIncorporar el concentrado de tomate y echar la sal al final."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Los materiales, las herramientas y las notas de seguridad van primero. Con objetos cortantes, calor o productos químicos, siempre hace falta una nota de seguridad.", "parts": "Materiales | Pegamento para madera, un trapo\nHerramientas | Destornillador, dos prensas\nSeguridad | Abre una ventana mientras se seca el pegamento.", "title": "Arreglar una silla que cojea", "heading": "Guías prácticas, con la seguridad antes del primer paso"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Recuadros para rellenar | Porciones, tiempos, ingredientes, pasos y consejos. No hay que diseñar nada. | checks | Porciones ; Ingredientes ; Pasos | sky\nUna página en papel | Cada receta se imprime en una página. Los miembros pueden imprimir el libro entero, con índice. | list | Sopas ; Comida del domingo ; Cosas con manzana | pink", "heading": "Un recetario familiar que se usa de verdad"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.", "title": "Regístrate gratis"}, {"body": "Los recuadros ya están listos.", "title": "Elige recetario o guía práctica"}, {"body": "Empieza por la que siempre te piden.", "title": "Escribe una receta"}], "heading": "Empieza en 3 pasos"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Empieza un recetario, agrega una receta como capítulo y publícala cuando esté lista. Hasta entonces es privada.", "question": "¿Cómo hago un recetario familiar?"}, {"answer": "Sí. Puedes imprimir una sola receta o el libro entero con índice.", "question": "¿Puedo imprimirlo?"}, {"answer": "Sí, de 1 a 99, y las cantidades cambian con ellas.", "question": "¿Los lectores pueden cambiar las porciones?"}, {"answer": "No. De cada receta responde quien la escribe, y cualquier lector puede avisar de un error.", "question": "¿Ustedes prueban las recetas?"}], "heading": "Antes de ponerte a cocinar"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Escribir | Todos los formatos en un solo editor | /c/write\nPara docentes | Una guía práctica como tarea | /c/teachers", "heading": "Más cosas para probar"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Escribe la receta que todo el mundo te pide", "second_label": "Ver cómo se escribe aquí"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Escribe un recetario o una guía práctica en línea", "description": "Escribe recetas y guías prácticas en línea, paso a paso. Los lectores cambian las porciones y siguen un paso a la vez. Es gratis."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Escuelas, bibliotecas, editoriales y patrocinadores: cuéntennos qué tienen en mente.", "title": "Trabajen con nosotros"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Espacios de clase privados donde los estudiantes escriben y leen lo que escriben los demás, con un docente a cargo.", "title": "Escuelas"}, {"body": "Meses de escritura, ideas para escribir y concursos para lectores.", "title": "Bibliotecas y festivales"}, {"body": "Anuncios acordes con la página, iguales para todos, nunca dentro de una historia.", "title": "Patrocinadores"}], "heading": "Con quién trabajamos"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Una persona lee cada mensaje.", "heading": "Hablemos", "button_label": "Contáctanos"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "Lo gratis sigue siendo gratis. Por ahora, Premium está abierto para todos. Regístrate a más tardar el 31 de enero de 2027: Pro gratis durante 12 meses.", "title": "Planes Gratis, Pro y Premium.", "button_label": "Regístrate gratis", "title_accent": "Pro y Premium llegan pronto.", "member_button_label": "Volver a leer"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Gratis | Ya abierto\nLeer, escribir y comentar\nParticipar en foros y espacios\n3 estanterías de 10 historias\nEstadísticas de 30 días\nHistorial de versiones de 14 días\n## Pro | Próximamente | Todo lo de Gratis, y además:\n10 estanterías, sin límite de historias\n30 capítulos sin conexión, cuando salgan las aplicaciones\nEstadísticas de 12 meses, con continuidad de lectura y países\nHistorial de versiones de 30 días\nStory Atlas para 2 series\n## Premium | Abierto a todos los miembros en el periodo de prueba | Todo lo de Pro, y además:\nSin publicidad\nEstanterías sin límite\nCapítulos sin conexión sin límite\nStory Atlas para todas las series\nHistorial de versiones completo\nTodas las estadísticas, con descarga en CSV", "heading": "Qué incluye cada plan"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "Por ahora, la publicidad está en pausa. Cuando vuelva, nunca será personalizada.", "rows": "# Lectura\nHistorias y clásicos | Historias nuevas y {{classicsCount}} clásicos | ✓ | ✓ | ✓\nEstanterías | Privadas hasta que las compartas | 3 estanterías de 10 historias | 10 estanterías, sin límite de historias | Sin límite\nCapítulos sin conexión | En las aplicaciones, cuando salgan | ✗ | 30 capítulos | Sin límite\nSin publicidad | Nada entre tú y la página siguiente | ✗ | ✗ | ✓\n# Escritura\nEscribir, publicar y conversar | Capítulos, comentarios en las líneas, foros y espacios | ✓ | ✓ | ✓\nHistorial de versiones | Recupera cualquier borrador | 14 días | 30 días | Todas las versiones\nStory Atlas | Personajes, lugares, ideas y actos junto al borrador | Todas las partes, con límites | Más espacio que en Gratis | Sin límites | Partes: Personajes, Mundo de la historia, Ideas, Trama, Planes de los capítulos y Promoción, en todos los planes y dispositivos. Gratis: hasta 5 personajes por historia, 3 grupos de detalles por personaje, 30 entradas del mundo de la historia, 10 ideas y 3 actos. Pro: más de cada cosa que en Gratis, y un Atlas compartido por una serie, para 2 series como máximo. Premium: sin límite en ninguna parte, y un Atlas compartido para cada serie. Cuando se aplica un límite, no se elimina nada de lo hecho antes.\nAtlas de la serie | Un mundo compartido para todos los libros de una serie | ✗ | 2 series | Todas las series\nOcultar una historia de los buscadores | En {{productName}} se sigue encontrando | ✗ | ✗ | ✓\n# Lectores y estadísticas\nTotales desde el capítulo 1 | Lecturas, me gusta y comentarios de cada historia | ✓ | ✓ | ✓\nEstadísticas de la historia | Qué capítulos mantienen a los lectores | 30 días | 12 meses | Todas las estadísticas, de siempre\nContinuidad de lectura y países | Dónde dejan de leer los lectores y dónde están | ✗ | ✓ | ✓\nMe gusta y comentarios por cada 100 lecturas | Una comparación justa entre capítulos | ✗ | ✓ | ✓\nDescargar las estadísticas en CSV | Todos los números, en una hoja de cálculo | ✗ | ✗ | ✓", "columns": "Gratis | Ya abierto\nPro | Próximamente\nPremium | Abierto a todos los miembros en el periodo de prueba", "heading": "Los planes, lado a lado"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "Premium es gratis hasta que empiecen los planes. Nadie paga sin haberlo elegido.", "heading": "Todas las funciones están abiertas durante el periodo de prueba"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "Los precios todavía no están decididos, y ahora nadie paga. {{productName}} publica los precios antes de que empiece cualquier plan.", "question": "¿Cuánto costarán Pro y Premium?"}, {"answer": "Cada miembro se queda en Gratis o elige un plan. Quienes se registran a más tardar el 31 de enero de 2027 tienen Pro gratis durante 12 meses, o 24 con un enlace de invitación.", "question": "¿Qué pasa cuando termine el periodo de prueba?"}, {"answer": "No. Los estudiantes de una escuela con un espacio de clase tienen Premium gratis.", "question": "¿Pagan los estudiantes?"}], "heading": "Antes de elegir"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Prueba ahora todas las funciones", "button_label": "Regístrate gratis"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "Planes Gratis, Pro y Premium", "description": "Compara Gratis, Pro y Premium. Leer y escribir es gratis siempre. Pro y Premium llegan pronto, y en el periodo de prueba todos tienen Premium."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Escribe un nombre, pulsa Enter y luego lo que dice.", "title": "Escribe una obra de teatro en línea. El formato se pone solo.", "button_label": "Regístrate gratis", "member_button_label": "Empezar una historia"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(El hueco de un ascensor. Dos linternas.)\nMARA: ¿Fuiste tú?\nTEO: Te iba a preguntar lo mismo.\n(El ascensor se para a mitad de camino.)\nMARA: Entonces, ¿quién está cantando?", "heading": "Prueba el formato de teatro", "typed_label": "Escrito o pegado", "readers_label": "Lo que ven los lectores"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Cambia el nombre en el reparto y también cambia en los parlamentos de la escena abierta.", "name": "Mara", "scene": "Mara: ¿Fuiste tú?\nTeo: Te iba a preguntar lo mismo.\n(El ascensor se para a mitad de camino.)\nMara: Entonces, ¿quién está cantando?", "heading": "Cambia el nombre de un personaje una sola vez", "field_label": "Nombre en el reparto"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "Un reparto | Hasta 60 personajes, cada uno con una línea sobre quién es. | list | Mara, lo cuenta todo ; Teo, nunca susurra\nLos nombres se completan solos | Escribe una letra y elige en el reparto. | pick | M ; Mara ; Sra. Dobre\nAcotaciones | Empieza con un paréntesis. El texto pasa a cursiva. | direction | (Se apagan las luces.)\nUn plan por actos | El Story Atlas guarda los actos y quién sale en cada escena. | list | Acto 1, tres escenas ; Acto 2, dos escenas", "heading": "Un formato pensado para el escenario"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.", "title": "Regístrate gratis"}, {"body": "El editor se abre con el formato de teatro.", "title": "Elige Teatro"}, {"body": "Con dos personas y un problema basta.", "title": "Escribe la primera escena"}], "heading": "Empieza en 3 pasos"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Sí. Si cada parlamento empieza con un nombre y dos puntos, los nombres y los parlamentos se colocan en su sitio.", "question": "¿Puedo pegar una obra ya escrita?"}, {"answer": "Sí. En la biblioteca hay obras clásicas que se leen sin cuenta.", "question": "¿También puedo leer obras de teatro aquí?"}, {"answer": "Todavía no. Cada obra la escribe una sola persona.", "question": "¿Podemos escribirla entre dos?"}, {"answer": "No. El formato está pensado para el teatro.", "question": "¿Sirve para guiones de cine?"}], "heading": "Antes de que se levante el telón"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Escribir | Todos los formatos en un solo editor | /c/write\nStory Atlas | Planear el reparto y la trama | /c/story-atlas", "heading": "Más cosas para probar"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Escribe la primera escena", "second_label": "Leer una obra clásica"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Escribir una obra de teatro en línea, con formato de guion", "description": "Escribe una obra de teatro en línea. Pon un nombre, pulsa Enter y escribe lo que dice. El reparto y el formato ya están ahí, gratis."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Para en cualquier línea. Mañana sigues desde ahí.", "title": "Lee historias en línea, gratis. Para el viaje de ida y el de vuelta.", "button_label": "Empezar a leer"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Haz clic en una línea para mover el marcapáginas.", "heading": "Niebla, de Miguel de Unamuno", "link_label": "Leer el capítulo I", "chapter_path": "/s/niebla-7x8i3q/v8huim5a", "passage_lines": "Al aparecer Augusto a la puerta de su casa extendió el brazo derecho,\ncon la mano palma abajo y abierta,\ny dirigiendo los ojos al cielo quedóse un momento parado en esta actitud estatuaria y augusta.\nNo era que tomaba posesión del mundo exterior,\nsino era que observaba si llovía."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "Historias populares esta semana"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} clásicos, y en cada uno decimos de dónde viene el texto. No hace falta cuenta.", "heading": "Libros clásicos gratis, en el idioma en que se escribieron", "link_label": "Explorar los clásicos", "classic_lines": "es | Español | Un paraguas cerrado es tan elegante como es feo un paraguas abierto. | Niebla, Miguel de Unamuno\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "El próximo capítulo te llega solo | Sigue una historia y recibe una notificación con cada capítulo nuevo. | message | Ya salió el capítulo 2 ; El coro de la mina de sal | pink\nElige un ambiente | Busca por ambiente, género, idioma o longitud. | tags | Reconfortante ; Triste ; De miedo ; Oscuro ; Esperanzador ; Acogedor ; Divertido ; Romántico ; Tenso | green\nGuarda libros en una estantería | Ponle nombre, llénala, y compártela o déjala en privado. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nModo noche a su hora | Entre las dos horas que elijas, los capítulos se abren sobre fondo negro. | clock | 22:00 ; hasta las 07:00 | sky", "heading": "Hecho para viajes cortos"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Historias terminadas"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Sí. Los clásicos se leen enteros sin cuenta. De las demás historias se ve el comienzo de cada capítulo, y con una cuenta gratis se abre el resto.", "question": "¿Puedo leer historias sin cuenta?"}, {"answer": "Sí. Todos los clásicos y todas las historias de {{productName}} se leen gratis.", "question": "¿Los libros clásicos son gratis?"}, {"answer": "Sí, en el navegador del teléfono. La cuenta recuerda la línea en todos los dispositivos.", "question": "¿Puedo leer en el teléfono?"}, {"answer": "No, {{productName}} no muestra publicidad ahora. Si vuelve, nunca será personalizada y nunca aparecerá en una historia.", "question": "¿Hay publicidad?"}, {"answer": "Una historia clasificada por encima de la edad de un miembro queda oculta en esa cuenta. Cualquier lector puede denunciar un capítulo, y una persona lee cada denuncia.", "question": "¿Cómo protege {{productName}} a los lectores más jóvenes?"}], "heading": "Antes de empezar"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Comunidad | Ver qué dicen los lectores de una línea | /c/together\nClubes de lectura | Leer un libro en grupo | /c/book-clubs", "heading": "Más cosas para probar"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Los clásicos no necesitan cuenta. Regístrate para seguir historias.", "heading": "Encuentra algo para el viaje de mañana", "second_label": "Regístrate gratis"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Lee historias y clásicos gratis en línea", "description": "Lee historias y libros clásicos gratis en línea, capítulo a capítulo. Con una cuenta gratis sigues donde lo dejaste. Los clásicos no necesitan cuenta."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "El Story Atlas guarda el plan al lado de los capítulos: quién es cada personaje, qué los une y qué pasa en cada momento.", "title": "Planea los personajes, los lugares y la trama", "button_label": "Regístrate gratis", "member_button_label": "Abrir el Story Atlas"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Sra. Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Sra. Dobre\nSra. Dobre | custom | Ilie Pavel | sabe la verdad sobre", "areas": "Personajes | 10\nRelaciones | 11\nMundo de la historia | 11\nTrama | 16\nIdeas | 6", "people": "Ana Pavel | abuela\nIon Pavel | antiguo minero\nIlie Pavel | la voz número quince\nMihai Rus | conductor de autobús\nElena Rus | enfermera\nMara Rus | protagonista | protagonist\nTeo Stan | mejor amigo\nBianca Ene | caramelos para la garganta\nSra. Dobre | directora del coro\nCorina Lup | primera soprano", "heading": "Story Atlas: El coro de la mina de sal", "cast_lines": "Mara Rus | Lo cuenta todo, canta de contralto\nTeo Stan | Mejor amigo, nunca susurra\nSra. Dobre | Dirige el coro, guarda el libro de registro\nIlie Pavel | La voz número quince\nElena Rus | La madre de Mara, enfermera", "entry_text": "El aire está a doce grados todo el año. El sonido llega lejos: una nota cantada junto a la pared del fondo vuelve casi tres segundos después. Así oye Mara por primera vez la voz número quince.", "idea_lines": "question | Mara Rus | ¿Mara se equivoca alguna vez al contar?\nidea | la mina de sal | El eco es más corto cuando Ilie está en la sala.\ntodo | el ascensor | Comprobar el horario del ascensor en 1974.\ndecision | Sra. Dobre | La Sra. Dobre lo sabía. Se descubre en el capítulo 15. | done", "sheet_role": "Protagonista · narra 10 capítulos", "rules_label": "Reglas que hay que respetar", "sheet_lines": "appearance | Bajita, con una bufanda verde que nunca se quita bajo tierra.\nvoice | Cuenta en voz baja. Da dos golpecitos en la baranda del ascensor.\nwants | Demostrar que el niño número quince existe.\nsecrets | Arrancó una página del libro de registro en el capítulo 9.", "world_names": "La mina de sal\nLa sala del coro\nEl ascensor\nEl coro de los jueves\nLa inundación de 1974\nLa voz número quince: las reglas", "world_rules": "En el ascensor caben ocho niños, así que hace dos viajes.\nMás abajo de la taquilla, los teléfonos no tienen señal.", "act_chapters": "Acto 1 · Quince | 1 | Quince | Mara Rus | 2400 | published\nActo 1 · Quince | 2 | El niño del suéter gris | Mara Rus | 1980 | published\nActo 1 · Quince | 3 | Mara hace preguntas | Mara Rus | 2500 | published\nActo 2 · La búsqueda | 6 | Las fotos de los turistas | Mara Rus | 2200 | published\nActo 2 · La búsqueda | 8 | El ascensor se para | Sra. Dobre | 2520 | published\nActo 3 · El nombre número quince | 14 | El libro de registro | Mara Rus | 1840 | published\nActo 3 · El nombre número quince | 16 | Primavera | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "El plan es privado hasta que abras una parte a los lectores. Entonces cada personaje aparece a partir del capítulo que elijas.", "title": "Lo que ven los lectores", "heading": "Comparte el plan sin revelar el final", "story_name": "El coro de la mina de sal", "shared_cast": "Mara Rus | Lo cuenta todo, canta de contralto | 1\nTeo Stan | Mejor amigo, nunca susurra | 1\nElena Rus | La madre de Mara, enfermera | 3\nSra. Dobre | Dirige el coro, guarda el libro de registro | 9", "reached_label": "Alguien que ha leído hasta el:"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Enlaza un nombre con su página | Escribe un nombre entre corchetes dobles y se convierte en un enlace. | link | ¿[[Mara Rus]] se equivoca alguna vez? ; Se escribe [[Mara Rus]] | pink\nBusca en todo el plan | Personajes, lugares, capítulos, escenas y notas. | search | ascensor ; El ascensor ; Mundo de la historia ; El ascensor se para ; Capítulo 8 | green\nUn solo Atlas para toda la serie | Los libros comparten personajes y lugares. | series | Libro 1 ; Libro 2 ; Libro 3 | yellow\nLlévatelo en PDF | Elige las partes que quieres descargar. | checks | Personajes ; Mundo de la historia ; Trama ; Ideas | sky", "heading": "Personajes, lugares y trama, conectados"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.", "title": "Regístrate gratis"}, {"body": "El Atlas se abre con ella.", "title": "Ponle título a la historia"}, {"body": "Basta con un nombre. Lo demás puede esperar.", "title": "Agrega el primer personaje"}], "heading": "Empieza en 3 pasos"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[Cómo funciona el Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Dale a cada uno su página en el Story Atlas: aspecto, voz, deseos y secretos. El mapa de relaciones y el árbol genealógico muestran qué los une.", "question": "¿Cómo hago para no perderme con mis personajes?"}, {"answer": "Solo las partes que abres para ellos, y solo hasta el capítulo al que han llegado. Un personaje o un lugar puede seguir siendo privado.", "question": "¿Los lectores pueden ver el plan?"}, {"answer": "Sí. Hasta que empiecen los planes, todos los miembros lo usan entero gratis.", "question": "¿El Story Atlas es gratis?"}], "heading": "Antes de empezar a planear"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Escribir | Probar el editor | /c/write\nGuías de escritura | Cómo crear un personaje | /guides", "heading": "Más cosas para probar"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Empieza con un solo nombre", "second_label": "Ver un Atlas terminado"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Story Atlas: planea una historia y sus personajes", "description": "Planea una historia en un solo lugar: personajes, relaciones, lugares, trama e ideas. El plan es privado hasta que abras una parte a los lectores."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Los estudiantes escriben, se leen entre sí y comentan lo que escriben los demás. Solo entra la clase.", "title": "Escritura creativa para escuelas, en un espacio privado", "button_label": "Crear un espacio de clase"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Escritura creativa", "task_due": "Entrega: viernes, 23:59", "room_meta": "Privado · 24 estudiantes", "task_title": "Una historia de fantasmas en 500 palabras", "student_lines": "Luna Musgo | Entregada el martes\nTinta y Hiedra | Borrador, 640 palabras\nTeo Vale | Entregada el lunes", "task_reminder": "Recordatorio el jueves"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Abre un espacio de clase y reparte el código. Los estudiantes entran con él.", "title": "Prepara la clase"}, {"body": "Una consigna, una fecha límite y un recordatorio el día antes.", "title": "Pon la primera tarea"}, {"body": "Los estudiantes comentan una línea de alguien de la clase y dan puntos de clase. Sin ranking.", "title": "Haz que intercambien opiniones"}, {"body": "Para quienes terminaron o para un concurso de la clase.", "title": "Imprime los diplomas"}], "heading": "Tareas de escritura para las primeras cuatro semanas"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Cada estudiante tiene 10 puntos por semana y da de 1 a 3 al capítulo de alguien de la clase. Quien lo escribió ve los puntos y el mensaje, nunca quién los envió. Los puntos los activa cada docente.", "heading": "Puntos de clase para los textos que destacan", "point_lines": "La casa del número 0 | Luna Musgo | 2\nUn fantasma muy educado | Teo Vale | 1\nTarea a medianoche | Tinta y Hiedra | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Elige un color, un diseño y el sello: nuestro gato o el escudo de la escuela. El diploma muestra el seudónimo. Cada docente puede escribir los nombres reales para las copias impresas, y {{productName}} nunca los guarda.", "heading": "Diplomas para los estudiantes, con los colores de la escuela", "class_name": "Escritura creativa", "person_name": "Luna Musgo", "teacher_name": "Carmen Ríos", "programme_name": "el concurso de historias de fantasmas"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Por escuela. Escríbenos para pedir un presupuesto.", "title": "Precio"}, {"body": "Sin nombres reales. Guardamos un nombre de usuario, un correo electrónico y una fecha de nacimiento, en la UE, en Irlanda.", "title": "Datos de los estudiantes"}, {"body": "Ninguna en los espacios de clase.", "title": "Publicidad"}, {"body": "Cada estudiante da su fecha de nacimiento. La madre, el padre o el tutor legal da su consentimiento donde la ley lo pide.", "title": "Edad y consentimiento"}, {"body": "Abierto a escuelas de todo el mundo.", "title": "Países"}], "heading": "Lo primero que pregunta la dirección de una escuela"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "Quien da la clase y los estudiantes de esa clase. Nuestro equipo de moderación puede abrirla para atender una denuncia. Los buscadores no tienen acceso.", "question": "¿Quién puede ver lo que escriben los estudiantes?"}, {"answer": "Con el código o el enlace que les da su docente. Se puede crear un código nuevo en cualquier momento, y el anterior deja de funcionar.", "question": "¿Cómo entran los estudiantes en una clase?"}, {"answer": "No. Todas las escuelas, públicas o privadas, pagan una licencia por los espacios de clase. La licencia mantiene la publicidad fuera de la clase. Los datos de los estudiantes nunca se venden.", "question": "¿Es gratis para las escuelas?"}], "heading": "Antes de la primera clase"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Escribir | El editor que usan los estudiantes | /c/write\nTeatro | Una obra para el grupo de teatro | /c/plays", "heading": "Más cosas para probar"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Dinos cuál es la escuela y cuántas clases son.", "heading": "Crea un espacio de clase", "button_label": "Escríbenos"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Escritura creativa para clases, en un espacio privado", "description": "Un espacio de escritura privado para cada clase, tareas con fecha límite, concursos sin ranking y diplomas. Sin publicidad en la clase."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Haz clic en una línea para ver lo que dijeron los lectores.", "title": "Una comunidad de escritura que habla de historias, línea a línea", "button_label": "Regístrate gratis", "member_button_label": "Ver los foros"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Aquí todavía no hay comentarios.", "heading": "El coro de la mina de sal, capítulo 1", "talk_lines": "# Mara volvió a contar las voces.\n@bookfox | Cuenta cuando tiene miedo. Qué buen detalle.\n> @inkwolf · escribe la historia | Lo aprendió de su abuela.\n# Catorce.\n# Luego, desde el fondo de la mina, una más. | open\n@teo_ink | Esta la leí dos veces.\n@bookfox | ¿Es Ilie? Dime que es Ilie.\n> @inkwolf · escribe la historia | El capítulo 3 lo sabe.\n# Nadie se dio la vuelta.\n@teo_ink | Cinco palabras y tuve que dejar la taza en la mesa."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "Los foros están abiertos a todo el mundo. Un espacio es el rincón de un grupo, con sus propias reglas.", "heading": "Foros y espacios para quienes escriben", "left_link": "Ver los foros | /forums", "left_intro": "Por ejemplo, de esto:", "left_lines": "Intercambio: dos capítulos por dos capítulos | Opiniones\nUn villano que cree tener razón | Consejos de escritura\n¿Qué lees de camino al trabajo? | Lectura", "left_title": "Habla en los foros", "right_link": "Ver cómo funcionan los espacios | /spaces", "right_intro": "Un espacio puede tratar de:", "right_lines": "Una historia | Con sus lectores, capítulo a capítulo\nUn género | Fantasía, novela negra, cartas de amor\nUna costumbre | Un poema cada martes", "right_title": "Crea un espacio"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "Sobre una sola línea | Los lectores comentan las palabras exactas, no solo al final. | message | “… una más”. ; 3 comentarios | yellow\nMensajes, como tú quieras | Te puede escribir cualquiera, solo las personas que sigues o nadie. | tags | Cualquiera ; Las personas que sigo ; Nadie | sky\nBloquea a una persona | Una persona bloqueada no puede comentar ni escribirte. | lock | Persona bloqueada | green\nUna persona lee cada denuncia | No hace falta cuenta para denunciar. | flag | Denunciar | pink", "heading": "Opiniones que ayudan al próximo capítulo"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.", "title": "Regístrate gratis"}, {"body": "Una historia, un foro o un espacio.", "title": "Elige un lugar"}, {"body": "Basta con una frase sobre una línea.", "title": "Publica el primer comentario"}], "heading": "Empieza en 3 pasos"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "En las líneas de un capítulo publicado y en los foros, donde se intercambian capítulos.", "question": "¿Dónde puedo recibir opiniones sobre lo que escribo?"}, {"answer": "Cualquiera que tenga una cuenta y pueda abrir la historia. Quien la escribe puede desactivar los comentarios.", "question": "¿Quién puede comentar una historia?"}, {"answer": "Tú eliges quién te puede escribir: cualquiera, las personas que sigues o nadie. Los adultos nunca pueden enviar mensajes a menores de 16 años. Con 16 y 17 años, los mensajes de adultos están desactivados hasta que los actives.", "question": "¿Quién me puede enviar mensajes?"}, {"answer": "Nuestro equipo y las personas que moderan cada espacio. Una persona lee cada denuncia. Ninguna máquina filtra lo que la gente escribe.", "question": "¿Quién modera?"}], "heading": "Antes de participar"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Clubes de lectura | Crear un grupo | /c/book-clubs\nEscribir | Publicar un primer capítulo | /c/write", "heading": "Más cosas para probar"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Empieza por la línea que no te puedes quitar de la cabeza.", "heading": "Únete a la conversación", "second_label": "Ver los foros"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Comunidad de escritura en línea, con opiniones de lectores", "description": "Únete a una comunidad de escritura. Comenta una sola línea, intercambia opiniones en los foros y abre un espacio. Una persona lee cada denuncia."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Escribe lo que quieras. No se guarda nada hasta que te registres.", "intro": "Encuentra a quienes quieren leerlas. Los lectores siguen la historia y comentan las líneas que les gustan.", "title": "Escribe historias en línea, capítulo a capítulo", "button_label": "Regístrate gratis", "member_button_label": "Empezar una historia"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Prueba el editor", "button_label": "Guárdalo: regístrate gratis"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Un párrafo, tres pasos.", "note": "Lo leí dos veces en el autobús.", "heading": "De las notas del teléfono al capítulo uno", "note_by": "@bookfox", "passage": "Mara volvió a contar las voces. Catorce. Luego, desde el fondo de la mina, una más.", "highlight": "Luego, desde el fondo de la mina, una más.", "notes_meta": "Notas · 23:14", "notes_label": "En las notas del teléfono", "editor_label": "En el editor", "editor_title": "Quince", "published_label": "Publicado, con un comentario", "published_title": "El coro de la mina de sal · Capítulo 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "En el Story Atlas, los personajes, los lugares, la trama y las ideas están al lado de los capítulos. Todo es privado hasta que abras una parte a los lectores.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Sra. Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Sra. Dobre\nSra. Dobre | custom | Ilie Pavel | sabe la verdad sobre", "areas": "Personajes | 10\nRelaciones | 11\nMundo de la historia | 11\nTrama | 16\nIdeas | 6", "people": "Ana Pavel | abuela\nIon Pavel | antiguo minero\nIlie Pavel | la voz número quince\nMihai Rus | conductor de autobús\nElena Rus | enfermera\nMara Rus | protagonista | protagonist\nTeo Stan | mejor amigo\nBianca Ene | caramelos para la garganta\nSra. Dobre | directora del coro\nCorina Lup | primera soprano", "heading": "No pierdas de vista a ningún personaje", "link_label": "Ver el Story Atlas"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Todas las historias en un perfil | Con un seudónimo. Los borradores son privados. | cover | El coro de la mina de sal | sky\nLectores que vuelven | Tus seguidores reciben cada capítulo nuevo. | message | Ya salió el capítulo 2 ; El coro de la mina de sal | pink\nNo se pierde nada | Se guarda mientras escribes, en todos los dispositivos. | devices | Guardado ; Guardado ; Guardado | green\nTodos los derechos son de quien escribe | No vendemos las historias ni entrenamos IA con ellas. | byline | Escrito por ; ti | yellow", "heading": "Lo que tienes desde el capítulo uno"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Con Google, Microsoft, Discord o un correo electrónico. La edad mínima cambia según el país.", "title": "Regístrate gratis"}, {"body": "La portada aparece sola.", "title": "Ponle título a la historia"}, {"body": "Publícalo hoy o déjalo en privado.", "title": "Escribe el capítulo uno"}], "heading": "Empieza en 3 pasos"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Sí, escribir en {{productName}} es gratis. Hasta que empiecen los planes, todos los miembros tienen también Premium gratis. [Ver los planes](/c/plans)", "question": "¿Escribir es gratis?"}, {"answer": "La historia es de quien la escribe. {{productName}} solo puede mostrarla, y solo hasta que esa persona la elimine. [Condiciones de uso](/legal/terms)", "question": "¿De quién es la historia?"}, {"answer": "Cualquiera que tenga la edad de la clasificación de la historia. Sin cuenta, se ve el comienzo de cada capítulo. Las historias clasificadas para Adultos están cerradas para los miembros menores de 18 años.", "question": "¿Quién puede leerla?"}], "heading": "Antes de empezar"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Tener a mano los personajes y los lugares | /c/story-atlas\nTeatro | Escribir una escena con el formato ya puesto | /c/plays\nRecetarios | Recetas y guías prácticas, paso a paso | /c/cookbooks", "heading": "Más cosas para probar"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Publica el capítulo uno", "second_label": "Leer las guías de escritura"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Escribe y publica historias en línea, gratis", "description": "Escribe historias, poemas y ensayos en línea, gratis, capítulo a capítulo. Todo se guarda solo. El Story Atlas recuerda cada personaje y cada lugar."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "Lo gratis sigue siendo gratis. Por ahora, Premium está abierto para todos. Regístrate a más tardar el 31 de enero de 2027: Pro gratis durante 12 meses.", "title": "Planes Gratis, Pro y Premium.", "button_label": "Regístrate gratis", "title_accent": "Pro y Premium llegan pronto.", "member_button_label": "Volver a leer"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "Los precios todavía no están decididos, y ahora nadie paga. {{productName}} publica los precios antes de que empiece cualquier plan.", "question": "¿Cuánto costarán Pro y Premium?"}, {"answer": "Cada miembro se queda en Gratis o elige un plan. Quienes se registran a más tardar el 31 de enero de 2027 tienen Pro gratis durante 12 meses, o 24 con un enlace de invitación.", "question": "¿Qué pasa cuando termine el periodo de prueba?"}, {"answer": "No. Los estudiantes de una escuela con un espacio de clase tienen Premium gratis.", "question": "¿Pagan los estudiantes?"}], "heading": "Antes de elegir"}');

-- The version readers see now, and the newest one of each later date (Plans from 1 February 2027).
-- Older versions stay as they were. Blocks and search fields go in one update, because each update of
-- a version checks every language of it again.
with shown_versions as (
  select live.id from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where live.id is not null
  union
  (select distinct on (planned.page_id, planned.show_from) planned.id
   from public.landing_page_versions as planned
   where planned.status = 'published' and planned.show_from > public.romania_today()
   order by planned.page_id, planned.show_from, planned.published_at desc, planned.created_at desc)
),
new_content as (
  select versions.id,
    versions.content || jsonb_build_object('blocks', (
      select jsonb_agg(
        case when translated.words is null then blocks.block
             else blocks.block || jsonb_build_object('es', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('es', search_words.words)) end
      as content
  from public.landing_page_versions as versions
  join shown_versions on shown_versions.id = versions.id
  join public.landing_pages as pages on pages.id = versions.page_id
  left join landing_words as search_words on search_words.page_slug = pages.slug
    and search_words.english_md5 = md5((versions.content -> 'search' -> 'en')::text)
)
update public.landing_page_versions as versions
set content = new_content.content
from new_content
where new_content.id = versions.id and new_content.content is distinct from versions.content;
