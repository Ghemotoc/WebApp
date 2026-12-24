/*
 * Migration: the Portuguese words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Portugal and Brazil (story S1-E18-12; Robert, 23 Dec 2026, 06:45 UTC: Portuguese is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/pt/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: Portuguese stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Portugal and Brazil.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the Portuguese names.
 *   2. The emergency number, helplines and reporting page for Portugal and Brazil (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in Portuguese, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in Portuguese, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/677-portuguese-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('pt', given.name)
from (values
  ('literary_fiction', 'Ficção literária'),
  ('contemporary_fiction', 'Ficção contemporânea'),
  ('historical_fiction', 'Ficção histórica'),
  ('family_saga', 'Saga familiar'),
  ('coming_of_age', 'Romance de formação'),
  ('womens_fiction', 'Ficção feminina'),
  ('psychological_fiction', 'Ficção psicológica'),
  ('philosophical_fiction', 'Ficção filosófica'),
  ('political_fiction', 'Ficção política'),
  ('biographical_fiction', 'Ficção biográfica'),
  ('religious_fiction', 'Ficção religiosa e espiritual'),
  ('lgbtq_fiction', 'Ficção LGBTQ+'),
  ('war_fiction', 'Histórias de guerra e militares'),
  ('westerns', 'Faroeste'),
  ('sea_stories', 'Histórias do mar'),
  ('action_adventure', 'Ação e aventura'),
  ('humorous_fiction', 'Ficção de humor'),
  ('satire', 'Sátira'),
  ('absurdist_fiction', 'Ficção do absurdo'),
  ('experimental_fiction', 'Ficção experimental'),
  ('magical_realism', 'Realismo mágico'),
  ('short_stories', 'Contos'),
  ('flash_fiction', 'Microcontos'),
  ('novellas', 'Novelas'),
  ('epistolary_fiction', 'Ficção epistolar'),
  ('folklore', 'Folclore e lendas'),
  ('myth_retellings', 'Mitos recontados'),
  ('fables', 'Fábulas'),
  ('holiday_stories', 'Histórias de Natal e festas'),
  ('crime', 'Crime'),
  ('mystery', 'Mistério'),
  ('detective_fiction', 'Detetive'),
  ('cosy_mystery', 'Mistério leve'),
  ('police_procedural', 'Investigação policial'),
  ('historical_mystery', 'Mistério histórico'),
  ('noir', 'Noir'),
  ('heist', 'Histórias de assalto'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Thriller psicológico'),
  ('domestic_thriller', 'Thriller doméstico'),
  ('legal_thriller', 'Thriller jurídico'),
  ('political_thriller', 'Thriller político'),
  ('medical_thriller', 'Thriller médico'),
  ('techno_thriller', 'Thriller tecnológico'),
  ('espionage', 'Espionagem'),
  ('suspense', 'Suspense'),
  ('horror', 'Terror'),
  ('psychological_horror', 'Terror psicológico'),
  ('gothic', 'Gótico'),
  ('ghost_stories', 'Histórias de fantasmas'),
  ('cosmic_horror', 'Horror cósmico'),
  ('folk_horror', 'Terror folclórico'),
  ('paranormal', 'Paranormal'),
  ('vampires', 'Vampiros'),
  ('shapeshifters', 'Lobisomens e metamorfos'),
  ('zombies', 'Zumbis'),
  ('fantasy', 'Fantasia'),
  ('epic_fantasy', 'Fantasia épica'),
  ('high_fantasy', 'Alta fantasia'),
  ('urban_fantasy', 'Fantasia urbana'),
  ('dark_fantasy', 'Fantasia sombria'),
  ('historical_fantasy', 'Fantasia histórica'),
  ('romantasy', 'Romantasia'),
  ('sword_and_sorcery', 'Espada e feitiçaria'),
  ('cosy_fantasy', 'Fantasia aconchegante'),
  ('portal_fantasy', 'Fantasia de portal'),
  ('fairy_tale_retellings', 'Contos de fadas recontados'),
  ('superheroes', 'Super-heróis'),
  ('litrpg', 'LitRPG e GameLit'),
  ('science_fiction', 'Ficção científica'),
  ('space_opera', 'Space opera'),
  ('hard_science_fiction', 'Ficção científica hard'),
  ('military_science_fiction', 'Ficção científica militar'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Distopia'),
  ('utopian', 'Utopia'),
  ('post_apocalyptic', 'Pós-apocalíptico'),
  ('time_travel', 'Viagem no tempo'),
  ('alien_contact', 'Contato alienígena'),
  ('alternative_history', 'História alternativa'),
  ('climate_fiction', 'Ficção climática'),
  ('romance', 'Romance'),
  ('contemporary_romance', 'Romance contemporâneo'),
  ('historical_romance', 'Romance histórico'),
  ('regency_romance', 'Romance da Regência'),
  ('romantic_comedy', 'Comédia romântica'),
  ('romantic_suspense', 'Suspense romântico'),
  ('paranormal_romance', 'Romance paranormal'),
  ('fantasy_romance', 'Romance de fantasia'),
  ('science_fiction_romance', 'Romance de ficção científica'),
  ('dark_romance', 'Dark romance'),
  ('lgbtq_romance', 'Romance LGBTQ+'),
  ('sports_romance', 'Romance esportivo'),
  ('erotic_romance', 'Romance erótico'),
  ('erotica', 'Erótico'),
  ('young_adult', 'Jovem adulto'),
  ('ya_contemporary', 'Jovem adulto contemporâneo'),
  ('ya_fantasy', 'Fantasia jovem adulta'),
  ('ya_romance', 'Romance jovem adulto'),
  ('ya_science_fiction', 'Ficção científica jovem adulta'),
  ('ya_dystopian', 'Distopia jovem adulta'),
  ('ya_mystery_thriller', 'Mistério e thriller jovem adulto'),
  ('ya_horror', 'Terror jovem adulto'),
  ('ya_paranormal', 'Paranormal jovem adulto'),
  ('ya_historical', 'Histórico jovem adulto'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Ficção infantil'),
  ('middle_grade', 'Dos 8 aos 12 anos'),
  ('picture_books', 'Livros ilustrados'),
  ('early_readers', 'Primeiras leituras'),
  ('fairy_tales', 'Contos de fadas'),
  ('bedtime_stories', 'Histórias para dormir'),
  ('animal_stories', 'Histórias de animais'),
  ('childrens_adventure', 'Aventura infantil'),
  ('childrens_fantasy', 'Fantasia infantil'),
  ('childrens_mystery', 'Mistério infantil'),
  ('school_stories', 'Histórias de escola'),
  ('funny_stories_for_children', 'Histórias engraçadas para crianças'),
  ('lyric_poetry', 'Poesia lírica'),
  ('free_verse', 'Verso livre'),
  ('sonnets', 'Sonetos'),
  ('haiku', 'Haicais'),
  ('narrative_poetry', 'Poesia narrativa'),
  ('epic_poetry', 'Poesia épica'),
  ('prose_poetry', 'Poesia em prosa'),
  ('ballads', 'Baladas'),
  ('odes', 'Odes'),
  ('elegies', 'Elegias'),
  ('epigrams', 'Epigramas'),
  ('spoken_word', 'Poesia falada'),
  ('love_poetry', 'Poesia de amor'),
  ('nature_poetry', 'Poesia da natureza'),
  ('spiritual_poetry', 'Poesia espiritual'),
  ('political_poetry', 'Poesia política'),
  ('humorous_poetry', 'Poesia humorística'),
  ('experimental_poetry', 'Poesia experimental'),
  ('poetry_for_children', 'Poesia infantil'),
  ('erotic_poetry', 'Poesia erótica'),
  ('plays', 'Peças de teatro'),
  ('screenplays', 'Roteiros de cinema'),
  ('monologues', 'Monólogos'),
  ('personal_essays', 'Ensaios pessoais'),
  ('literary_essays', 'Ensaios literários'),
  ('humorous_essays', 'Ensaios de humor'),
  ('memoir', 'Memórias'),
  ('autobiography', 'Autobiografia'),
  ('biography', 'Biografia'),
  ('letters_and_diaries', 'Cartas e diários'),
  ('travel_writing', 'Literatura de viagem'),
  ('nature_writing', 'Natureza e meio ambiente'),
  ('food_writing', 'Comida e bebida'),
  ('history', 'História'),
  ('military_history', 'História militar'),
  ('true_crime', 'Crimes reais'),
  ('philosophy', 'Filosofia'),
  ('religion_and_spirituality', 'Religião e espiritualidade'),
  ('psychology', 'Psicologia'),
  ('self_help', 'Autoajuda'),
  ('health_and_wellbeing', 'Saúde e bem-estar'),
  ('parenting_and_family', 'Pais e família'),
  ('popular_science', 'Divulgação científica'),
  ('politics_and_society', 'Política e sociedade'),
  ('cultural_criticism', 'Crítica cultural'),
  ('literary_criticism', 'Crítica literária'),
  ('arts_and_music', 'Arte e música'),
  ('film_and_television', 'Cinema e televisão'),
  ('sport', 'Esporte'),
  ('business_and_economics', 'Negócios e economia'),
  ('writing_and_craft', 'Escrita e técnica'),
  ('cookery', 'Culinária'),
  ('crafts_and_making', 'Artesanato'),
  ('home_and_garden', 'Casa e jardim')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'pt';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('pt', given.name)
from (values
  ('feel_good', 'Alto-astral'),
  ('sad', 'Triste'),
  ('scary', 'Assustadora'),
  ('raw', 'Crua'),
  ('twisty', 'Cheia de reviravoltas'),
  ('dark', 'Sombria'),
  ('hopeful', 'Esperançosa'),
  ('cosy', 'Aconchegante'),
  ('funny', 'Engraçada'),
  ('romantic', 'Romântica'),
  ('tense', 'Tensa'),
  ('nostalgic', 'Nostálgica')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'pt';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'pt', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Amor'),
  ('Marriage', 'Casamento'),
  ('Family', 'Família'),
  ('Childhood', 'Infância'),
  ('Youth', 'Juventude'),
  ('Old age', 'Velhice'),
  ('Friendship', 'Amizade'),
  ('Death', 'Morte'),
  ('Grief', 'Luto'),
  ('Faith', 'Fé'),
  ('Nature', 'Natureza'),
  ('The sea', 'O mar'),
  ('Animals', 'Animais'),
  ('War', 'Guerra'),
  ('Revolution', 'Revolução'),
  ('History', 'História'),
  ('Politics', 'Política'),
  ('Power', 'Poder'),
  ('Social class', 'Classe social'),
  ('Poverty', 'Pobreza'),
  ('Wealth', 'Riqueza'),
  ('Rural life', 'Vida no campo'),
  ('City life', 'Vida na cidade'),
  ('Women''s lives', 'Vida das mulheres'),
  ('Injustice', 'Injustiça'),
  ('Crime', 'Crime'),
  ('Justice', 'Justiça'),
  ('Revenge', 'Vingança'),
  ('Honour', 'Honra'),
  ('Betrayal', 'Traição'),
  ('Jealousy', 'Ciúme'),
  ('Ambition', 'Ambição'),
  ('Morality', 'Moral'),
  ('Guilt', 'Culpa'),
  ('Madness', 'Loucura'),
  ('Dreams', 'Sonhos'),
  ('Memory', 'Memória'),
  ('Exile', 'Exílio'),
  ('Homeland', 'Pátria'),
  ('Emigration', 'Emigração'),
  ('National identity', 'Identidade nacional'),
  ('Freedom', 'Liberdade'),
  ('Slavery', 'Escravidão'),
  ('Colonialism', 'Colonialismo'),
  ('Adventure', 'Aventura'),
  ('Journey', 'Viagem'),
  ('The supernatural', 'O sobrenatural'),
  ('Myth', 'Mito'),
  ('Legend', 'Lenda'),
  ('Magic', 'Magia'),
  ('Heroes', 'Heróis'),
  ('Humour', 'Humor'),
  ('Melancholy', 'Melancolia'),
  ('Loneliness', 'Solidão'),
  ('Art and artists', 'Arte e artistas'),
  ('Education', 'Educação'),
  ('Science', 'Ciência'),
  ('Mysticism', 'Misticismo'),
  ('Desire', 'Desejo'),
  ('Beauty', 'Beleza'),
  ('Time', 'Tempo'),
  ('Seasons', 'Estações do ano'),
  ('Mountains', 'Montanhas'),
  ('Folk tradition', 'Tradição popular'),
  ('Ancient world', 'Mundo antigo'),
  ('Middle Ages', 'Idade Média'),
  ('16th century', 'Século XVI'),
  ('17th century', 'Século XVII'),
  ('18th century', 'Século XVIII'),
  ('19th century', 'Século XIX'),
  ('20th century', 'Século XX'),
  ('public domain', 'Domínio público')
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
  ('PT', 'emergency', 1, 'Emergência 112', '112', 'https://www.gov.pt/guias/contactos-de-emergencia-em-portugal', null, null, 'High'),
  ('PT', 'child_helpline', 1, 'SOS Criança e Jovem', '116 111', 'https://www.gov.pt/guias/contactos-de-emergencia-em-portugal', null, null, 'High'),
  ('PT', 'csam_hotline', 1, 'Linha Alerta', null, 'https://linhaalerta.internetsegura.pt', 'Online', 'Online', 'Medium'),
  ('PT', 'crisis_youth', 1, 'Linha 1411', '1411', 'https://findahelpline.com/', '24/7', '24/7', 'Medium'),
  ('BR', 'emergency', 1, 'Polícia Militar', '190', 'https://www.unicef.org/brazil/media/33476/file', null, null, 'High'),
  ('BR', 'emergency', 2, 'SAMU', '192', 'https://www.unicef.org/brazil/media/33476/file', null, null, 'High'),
  ('BR', 'child_helpline', 1, 'Disque 100', '100', 'https://www.gov.br/mdh/pt-br/acesso-a-informacao/disque-100', '24/7', '24/7', 'High'),
  ('BR', 'csam_hotline', 1, 'SaferNet Brasil', null, 'https://new.safernet.org.br', 'Online', 'Online', 'Medium'),
  ('BR', 'crisis_youth', 1, 'CVV', '188', 'https://www.conass.org.br/prevencao-ao-suicidio-conta-com-ligacao-gratuita-em-todo-pais/', '24/7', '24/7', 'Medium')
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
select pg_temp.add_translation('help_page', given.page_key, 'pt',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Primeiros passos$w$, 'Comece aqui', false,
   $w$## A conta

Crie a conta com um e-mail, Google, Microsoft ou Discord. Informe a data de nascimento completa e escolha um nome de usuário. O pseudônimo pode vir depois.

## Escrever a primeira história

1. Abra **Escrever** e escolha **Nova história**.
2. Dê a ela um título, uma sinopse, uma categoria, um idioma e uma classificação.
3. Escreva o capítulo um. O rascunho é salvo enquanto você digita e continua privado até você publicar.

## Ler

Encontre histórias por categoria, popularidade ou data em [Ler](/discover). Siga um escritor para saber de novos capítulos.

## Precisa de outra coisa?

Leia [como funcionam as denúncias](/help/reporting-and-safety) ou [escreva para nós](/contact).$w$),
  ('how-to-block-someone', $w$Bloquear alguém$w$, 'Guias práticos', false,
   $w$O bloqueio vale na hora, e a outra pessoa não é avisada.

## Bloquear a partir de um perfil

1. Abra o perfil da pessoa.
2. Em **Algo errado aqui?**, pressione **Bloquear** com o nome dela.
3. Pressione **Bloquear** de novo para confirmar.

## Bloquear a partir de uma conversa

Na **Caixa de entrada**, abra a conversa, abra **Mais opções** e pressione **Bloquear**.

## O que um bloqueio faz

- Uma pessoa não vê mais o perfil, as histórias nem os capítulos da outra.
- Nenhuma das duas pode seguir a outra, e quem já seguia deixa de seguir.
- Quem você bloqueou não pode mandar mensagens para você.

## Desbloquear

Pressione **Desbloquear** no perfil da pessoa ou abra **Contas bloqueadas** nas [Configurações](/settings#privacy).

Alguém está violando as regras? [Denuncie](/help/how-to-report-something) também, para que um moderador possa agir.$w$),
  ('how-to-change-username-and-avatar', $w$Mudar o nome de usuário, o pseudônimo ou o avatar$w$, 'Guias práticos', false,
   $w$Tudo isso fica nas [Configurações](/settings#profile), em **Perfil**. Outras pessoas veem esses dados, por isso o nome verdadeiro nunca é necessário.

## Nome de usuário

É pelo nome de usuário que as pessoas encontram e mencionam você. Ele tem de 3 a 30 caracteres, sem espaços. Digite um novo e pressione **Salvar**. Ele pode mudar uma vez a cada 30 dias, e a página mostra a próxima data.

## Pseudônimo

O pseudônimo é opcional. Ele aparece nas histórias no lugar do nome de usuário. Se estiver vazio, aparece o nome de usuário. Ele também muda uma vez a cada 30 dias.

## Se um nome for recusado

Nomes com palavrões e nomes que parecem ser da nossa equipe são bloqueados. Se erramos, pressione **Peça a verificação de um moderador**.

## Avatar

1. Encontre **Avatar** e escolha o rosto, o cabelo, os óculos e as cores, ou pressione **Surpresa**.
2. Pressione **Salvar avatar**.

Os avatares são desenhados, por isso não há foto para enviar. Para voltar às iniciais, pressione **Usar as iniciais**. Escolha o círculo atrás delas em **Cor das iniciais**.

## Frase de apresentação e bio

A frase de apresentação é uma linha embaixo do nome, com até 80 caracteres. A bio tem até 300. As duas são públicas, por isso não inclua endereço, escola nem telefone.$w$),
  ('how-to-choose-who-reads', $w$Escolher quem lê uma história, terminá-la ou tirá-la do ar$w$, 'Guias práticos', false,
   $w$Quem escreve decide quem lê a história e pode mudar isso quando quiser.

## Escolher quem pode ler

Abra **Configurações da história** e encontre **Quem pode ler**.

- **Pública**: aparece em Ler, na busca, nas tags e no perfil.
- **Não listada**: só quem tem o link pode ler.
- **Privada**: só quem escreveu pode ler, mesmo com capítulos publicados.

## Marcar uma história como concluída

Ao publicar o capítulo final, ative **Este é o último capítulo**. A história passa a aparecer como **Concluída**. Para escrever mais, volte a **Situação** e escolha **Em andamento** nas **Configurações da história**.

## Tirar um capítulo do ar

Em **Organizar capítulos**, abra o menu do capítulo e pressione **Tirar do ar**. Os leitores não podem mais abri-lo. Os comentários ficam ocultos, não são excluídos.

## Excluir um capítulo

No mesmo menu, pressione **Excluir**. Os leitores perdem o capítulo na hora. Ele fica em **Excluídos recentemente** por 30 dias, e **Restaurar** o traz de volta. Depois disso, some definitivamente.

## Excluir uma história

1. Nas **Configurações da história**, encontre **Excluir esta história** e pressione **Excluir história**.
2. Digite o título para confirmar.

Os capítulos, os comentários e as notas somem junto. **Desfazer** funciona por 30 dias. Para guardar uma cópia, [baixe a história](/help/how-to-download-data) primeiro.$w$),
  ('how-to-class-space', $w$Entrar em um espaço de turma ou criar um$w$, 'Guias práticos', false,
   $w$Um espaço privado para uma só turma de escola. Nada nele é público, e não há anúncios nem patrocinadores.

## Entrar como estudante

1. Abra o link que o docente compartilhou, ou abra **Comunidade** na barra de cima e escolha **Entrar em uma turma**.
2. Digite o **Código da turma** que o docente deu. Os hifens são opcionais.
3. Pressione **Encontrar a turma** e depois **Entrar na turma**.

Primeira vez aqui? O código da turma também é um convite: crie a conta com ele, e a turma abre assim que a conta existir.

## Cuidar de um como docente

1. Abra as [Configurações](/settings) e encontre **Selo Docente**. Confirme um e-mail da escola ou envie uma prova de que você dá aulas. Verificamos a prova em cerca de dois dias úteis.
2. Crie o espaço de turma e gere um código da turma.
3. Compartilhe o código ou imprima a folha de convite para a turma.

O docente modera. A turma compartilha histórias, faz concursos de escrita e recebe certificados.$w$),
  ('how-to-comments-and-reactions', $w$Comentários, curtidas e reações$w$, 'Guias práticos', false,
   $w$Diga a quem escreve o que você achou. Com gentileza: uma pessoa lê cada denúncia.

## Curtir um capítulo

No fim de um capítulo, pressione **Curtir este capítulo**.

## Comentar

1. Embaixo do capítulo, escreva em **Adicionar um comentário**.
2. Se o comentário revela algo da história, marque **Ocultar como spoiler**.
3. Pressione **Publicar comentário**.

Para um só parágrafo, use **Comentar este parágrafo** ao lado dele. Para responder a alguém, pressione **Responder** embaixo do comentário.

## Reagir

Pressione **Adicionar uma reação** em um comentário e escolha uma: Coração, Fogo, Risada, Uau, Triste ou Estrela. Pressione de novo para tirar.

## Para quem escreve

Nas **Configurações da história**, **Quem pode comentar** tem três opções: **Todos**, **Só seguidores** ou **Ninguém**. **Pausar novos comentários** impede comentários novos por um tempo. Comentários que violam as regras podem ser [denunciados](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Capas e imagens$w$, 'Guias práticos', false,
   $w$Toda história tem uma capa, e os capítulos podem ter imagens. Uma imagem aparece assim que é enviada.

## Escolher uma capa

- **Capa automática**: feita com o título. Você não precisa fazer nada.
- **Desenhar uma capa**: escolha um dos fundos e depois, se quiser, **Mudar as cores**. Não precisa de direitos de imagem e aparece na hora.
- **Enviar uma imagem**: primeiro salve a história e depois envie a imagem nas **Configurações da história**.
- **Canva**: nas **Configurações da história**, conecte uma conta do Canva e crie a capa lá. Para trazer a capa, pressione Voltar no Canva.

Mude a capa quando quiser nas **Configurações da história**.

## Mudar a aparência do título

Em **Estilo**, escolha **Etiqueta**, **Título grande**, **Inicial**, **Imagem** ou **Personalizada**. **Personalizada** mostra a imagem enviada sem título. Pressione **Usar a capa automática** para voltar.

## Adicionar uma imagem a um capítulo

1. No editor de capítulos, ponha o cursor onde a imagem deve ficar.
2. Pressione **Inserir**, escolha **Imagem** e selecione o arquivo.
3. Escreva o texto alternativo (obrigatório): uma descrição curta para quem não pode ver a imagem.

## O que é permitido

- Lugares, coisas, desenhos e criações gráficas.
- Nunca a imagem de uma pessoa real.
- Só imagens que você fez ou tem o direito de usar.

## Quando uma imagem viola as regras

Pressione **Denunciar**, e um moderador olha a imagem no mesmo dia. Uma imagem que viola as regras é ocultada ou removida, e quem a enviou é informado do motivo.$w$),
  ('how-to-delete-account', $w$Excluir a conta$w$, 'Guias práticos', false,
   $w$Exclua a conta quando quiser, no site.

## Antes de começar

Se quiser guardar as histórias e os dados, [baixe tudo](/help/how-to-download-data) primeiro. As histórias, os capítulos, os rascunhos, os comentários e as mensagens são excluídos com a conta.

## Excluir

1. Abra as [Configurações](/settings#delete-account) e encontre **Excluir conta**.
2. Pressione **Excluir conta**.
3. **Entre de novo para confirmar**, para que ninguém mais possa fazer isso em um dispositivo com a conta aberta.
4. Digite o nome de usuário para confirmar.
5. Pressione **Excluir em 14 dias**.

A conta fecha na hora, e ninguém mais vê o perfil. Nós a excluímos definitivamente 14 dias depois.

## Mudou de ideia?

Entre na conta dentro desses 14 dias e escolha **Manter a conta**. Depois disso, não dá para recuperá-la.

Os posts dos fóruns ficam com o nome “Conta excluída”, para que as conversas continuem fazendo sentido. Se algum post também deve sumir, exclua-o antes.$w$),
  ('how-to-download-data', $w$Baixar dados e histórias$w$, 'Guias práticos', false,
   $w$Leve tudo com você, quando quiser.

## Baixar tudo

1. Abra as [Configurações](/settings#download-my-data) e encontre **Baixar dados**.
2. Pressione **Pedir os dados** e deixe a aba aberta. Uma notificação avisa quando o arquivo está pronto.
3. Pressione **Baixar ZIP** com a conta aberta.

O ZIP tem cada história em Word e em PDF, mais um arquivo de dados (JSON) que outros aplicativos podem ler: capítulos e rascunhos, comentários, as mensagens que você enviou, as estantes da biblioteca, a conta e as configurações.

## Baixar uma história

Em **Baixar histórias**, nas [Configurações](/settings#download-my-stories), escolha uma história, depois **Word**, **PDF** ou **Os dois**, e pressione **Pedir arquivos**. As histórias terminadas também podem virar um EPUB para leitores digitais.

O link para baixar funciona por sete dias, só com a conta aberta. Faça uma nova cópia quando quiser.$w$),
  ('how-to-follow-writers', $w$Seguir escritores e histórias$w$, 'Guias práticos', false,
   $w$Siga um escritor ou uma história para saber de novos capítulos.

## Seguir um escritor

1. Abra o perfil de quem escreve pelo nome em uma história ou em um comentário.
2. Pressione **Seguir**. O botão passa a dizer **Seguindo**.
3. A partir de agora, os novos capítulos enviam uma notificação. Pressione **Seguindo** de novo para parar.

## Seguir uma história

1. Abra a página da história.
2. Pressione **Seguir história** para saber só dos novos capítulos dessa história.

## Notificações

Os novos capítulos aparecem na **Caixa de entrada**. Escolha quais chegam também por e-mail em **Notificações**, nas [Configurações](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Fóruns e espaços$w$, 'Guias práticos', false,
   $w$Os fóruns são para conversar sobre escrita e leitura. Os espaços são grupos menores que os membros criam.

## Abrir um tópico

1. Abra **Comunidade** na barra de cima, depois **Fóruns**, e escolha um fórum.
2. Escolha **Novo tópico**, dê um título e escreva o primeiro post.
3. Pressione **Publicar o tópico**.

Responda a um tópico com **Responder**, no fim da página.

## Entrar em um espaço

Abra um espaço e pressione **Entrar no espaço**. Em alguns, a entrada é na hora; em outros, o responsável aprova.

## Criar um espaço

1. Abra **Comunidade**, depois **Espaços**, e escolha **Criar um espaço**.
2. Dê um nome, uma descrição e, se quiser, regras. Escolha quem pode ler, quem pode postar e como as pessoas entram.
3. Pressione **Criar espaço**. Como responsável, escolha moderadores para ajudar.

Os espaços separam as faixas etárias: um espaço criado por alguém com menos de 16 anos aceita só quem tem menos de 16, e um espaço criado por alguém com 16 anos ou mais aceita só quem tem 16 ou mais.$w$),
  ('how-to-log-in', $w$Entrar e recuperar o acesso a uma conta$w$, 'Guias práticos', false,
   $w$Há várias formas de entrar, por isso perder a senha nunca é perder a conta.

## Entrar sem senha

1. Abra [Entrar](/sign-in) e digite o e-mail da conta.
2. Pressione **Receber um link por e-mail** ou **Receber um código por e-mail**.
3. Abra o link ou digite o código de 6 números. Os dois valem por uma hora.

Não chegou nada? Olhe no spam ou em promoções e depois envie de novo.

## Criar uma nova senha

1. Na página para entrar, pressione **Esqueceu a senha?**
2. Digite o e-mail e pressione **Enviar link**.
3. Abra o link e escolha uma nova senha. O link funciona uma vez, por uma hora.

Uma nova senha fecha a conta em todos os outros dispositivos.

## Entrar com Google, Microsoft ou Discord

Pressione o botão com esse nome na página para entrar. Para conectar um deles a uma conta, abra as [Configurações](/settings#ways-to-log-in) e encontre **Formas de entrar**.

## Usar uma chave de acesso

Uma chave de acesso abre a conta com a impressão digital, o rosto ou o PIN do dispositivo. Adicione uma em **Formas de entrar**, com **Adicionar uma chave de acesso**. Da próxima vez, pressione **Usar uma chave de acesso**.

## Muitas tentativas erradas

A entrada fica em pausa por alguns minutos. A página diz quando tentar de novo. Criar uma nova senha funciona na hora.

## Outra pessoa está usando a conta

Abra **Dispositivos com a conta aberta** nas [Configurações](/settings#account), saia da conta no dispositivo que você não conhece e mude a senha.

Ainda não consegue entrar? [Escreva para nós](/contact).$w$),
  ('how-to-messages', $w$Mensagens$w$, 'Guias práticos', false,
   $w$As mensagens privadas são entre duas pessoas. Os moderadores só as leem quando uma das duas denuncia uma mensagem.

## Começar uma conversa

1. Abra a **Caixa de entrada** e pressione **Nova conversa**.
2. Escolha alguém da lista. Ela mostra as pessoas que você segue e que podem receber mensagens.
3. Para qualquer outra pessoa, abra o perfil dela e pressione **Mensagem**.

## Pedidos de mensagem

A primeira mensagem de alguém que você não segue chega em **Pedidos**. A pessoa não pode mandar mais até você pressionar **Aceitar pedido**. **Excluir pedido** tira o pedido sem avisar. **Prefiro não** envia uma resposta curta e gentil, e essa pessoa não pode pedir de novo por 30 dias.

## Quem pode mandar mensagens para você

Escolha em **Quem pode mandar mensagens para você**, nas [Configurações](/settings#messages). Para adultos, a opção inicial é **Todos**; para membros com menos de 18 anos, é **Pessoas que você segue**.

- Adultos nunca podem mandar mensagens a quem tem menos de 16 anos.
- Aos 16 ou 17 anos, as mensagens de adultos ficam desativadas, a menos que você as ative.

## Algo errado?

Abra **Mais opções** na conversa para bloquear ou denunciar. Veja [Bloquear alguém](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Classificações e etiquetas$w$, 'Guias práticos', false,
   $w$A classificação diz para quem é uma história. Ninguém vê uma história com classificação acima da sua idade.

## As três classificações

- **Para todos**: para quem já tem idade para ter uma conta; também serve para a turma. Pode ter violência e perigo leves, alguns palavrões, romance sem detalhes sexuais, temas tristes ou assustadores.
- **Jovens adultos**: para leitores com 16 anos ou mais. Pode ter palavrões fortes, violência mais intensa, sexo mencionado mas não descrito, drogas e álcool. Também pode ter automutilação tratada com cuidado, com uma nota de conteúdo quando for preciso.
- **Adultos**: para leitores com 18 anos ou mais. Pode ter sexo explícito entre adultos, violência explícita e o gênero Erótico, que sempre define a classificação Adultos.

Quem escreve e tem menos de 16 anos pode escolher só Para todos. Quem tem menos de 18 anos pode escolher Para todos ou Jovens adultos.

## Escolher a classificação

1. Ao começar uma história, ou depois nas **Configurações da história**, encontre **Etiquetas**.
2. Escolha a **Classificação**.
3. Para Jovens adultos e Adultos, marque todos os motivos que se aplicam, por exemplo linguagem forte ou temas sombrios. Os leitores veem os motivos antes de começar.

## As outras etiquetas

- **Fanfic** e **Paródia**, quando a história parte da obra de outra pessoa.
- **Trata de abuso ou coerção**: precisa da classificação Jovens adultos ou Adultos e de uma nota de conteúdo.
- **Nota de conteúdo**: algumas palavras suas sobre o que há na história.
- **Você usou IA?**: diga se a IA ajudou e como.

Se um moderador achar que uma classificação está errada, ele pode mudá-la e dizer o motivo a você. Ele nunca muda as palavras da história.$w$),
  ('how-to-reading-settings', $w$Configurações de leitura$w$, 'Guias práticos', false,
   $w$Deixe os capítulos mais confortáveis para os olhos. As escolhas valem para todos os capítulos, em todos os dispositivos.

## Mudar as configurações

1. Abra qualquer capítulo.
2. Pressione **Configurações de leitura** (o botão **Aa**).
3. Mude o que quiser. O capítulo muda na hora, e as escolhas são salvas sozinhas.

## O que você pode mudar

- **Fonte**: Literata, Inter, OpenDyslexic ou Atkinson.
- **Tamanho do texto**: maior ou menor, ou **Usar o tamanho do dispositivo**.
- **Espaço entre linhas**: Compacto, Normal ou Amplo.
- **Largura da linha**: Estreita, Média ou Larga.
- **Papel**: Branco, Sépia, Cinza ou Preto. **Noite pelo relógio** muda para a noite entre dois horários que você escolhe.
- **Tempo que falta**: mostra os minutos que faltam no capítulo, na barra ou na página.
- **Régua de leitura**: uma faixa que acompanha a linha que você está lendo.

O botão de dia e noite no rodapé muda o resto do site.$w$),
  ('how-to-report-something', $w$Denunciar algo$w$, 'Guias práticos', false,
   $w$Denuncie tudo o que viola as regras ou a lei. Uma pessoa da equipe de moderação lê cada denúncia.

## Denunciar no site

1. Encontre o botão **Denunciar** ao lado da história, do capítulo, do comentário, do perfil, da imagem, da mensagem, do tópico, do post ou do espaço.
2. Em **Por quê?**, escolha o motivo mais adequado.
3. Se ajudar, escreva algumas palavras em **Algo mais? (opcional)**.
4. Pressione **Enviar denúncia**.

A pessoa que você denuncia não fica sabendo quem a denunciou.

## Sem uma conta

Qualquer pessoa pode usar o [formulário público de denúncia](/report). As autoridades enviam ordens de remoção pelo mesmo formulário.

## O que acontece depois

Um moderador decide e avisa você. Acompanhe cada denúncia em [Denúncias e decisões](/my-reports). [Denúncias e segurança](/help/reporting-and-safety) explica as decisões e como contestá-las.

Está em perigo agora? Ligue para o número de emergência local. Na UE, é o 112.$w$),
  ('how-to-run-class-competitions', $w$Concursos da turma, pontos e certificados$w$, 'Guias práticos', false,
   $w$Estas ferramentas funcionam dentro de um [espaço de turma](/help/how-to-class-space). Só o docente da turma as ativa e conduz.

## Fazer um concurso

1. Nas configurações da turma, defina o **Ano escolar**.
2. Na página da turma, pressione **Começar um concurso da turma**.
3. Dê um nome, datas e de 1 a 6 critérios e depois pressione **Abrir o concurso**.
4. Quando ele terminar, pressione **Avaliar os trabalhos** e dê uma nota a cada um.
5. Escolha um Primeiro lugar e possíveis Finalistas e depois pressione **Publicar resultados**. Depois disso, os resultados não podem mudar.

É sempre o docente que escolhe quem vence. O site nunca escolhe. Antes do 8º ano não há Primeiro lugar nem Finalistas, e todos os estudantes que participam ficam como Participantes.

## Participar de um concurso como estudante

Abra a página da turma e pressione **Participar do concurso**. Participar é opcional, e você pode sair até o encerramento. Os critérios estão no mesmo cartão desde o começo.

## Dar pontos de turma

Os pontos de turma ficam desativados até o docente os ativar. Então cada estudante recebe pontos toda semana para dar a capítulos dos colegas.

1. Leia até o fim o capítulo de um colega.
2. Escolha os pontos, adicione uma nota curta se quiser e pressione **Dar pontos**.

Quem escreveu vê os pontos e a nota, nunca quem os deu. Só o docente vê os totais, e não há ranking. Os pontos não dados até domingo às 23:59, no horário da Romênia, se perdem.

## Assinar certificados

Depois de publicar os resultados, pressione **Emitir certificados**, confira a lista e pressione **Aprovar e assinar**. O nome do docente sai impresso em cada um.

Os certificados mostram o pseudônimo, ou o nome de usuário quando não há pseudônimo. Para cópias em papel com nomes verdadeiros, use **Exportar com nomes verdadeiros**. Os nomes entram só nos PDFs, e nós nunca os guardamos.

## Encontrar ou verificar um certificado

Os estudantes encontram os seus nas [Configurações](/settings), em **Certificados**. Cada certificado mostra um endereço da web e um código. Qualquer pessoa pode abrir o endereço e digitar o código para ver se o certificado é verdadeiro.$w$),
  ('how-to-schedule-chapters', $w$Programar capítulos$w$, 'Guias práticos', false,
   $w$Escreva com antecedência e deixe os capítulos irem ao ar sozinhos, no dia e na hora que você escolher.

## Programar um capítulo

1. Abra o capítulo no editor.
2. Pressione **Publicar capítulo**. Em **Quando publicar**, escolha **Mais tarde**.
3. Escolha a data e a hora. A hora é a deste dispositivo, e o capítulo vai ao ar até 5 minutos depois dela.
4. Pressione **Programar capítulo**.

**Organizar capítulos** o mostra como **Programado**, com a hora em que vai ao ar. Dá para programar até um ano antes.

## Mudar ou cancelar

Abra o capítulo, escolha outra hora e programe de novo, ou pressione **Cancelar programação** para mantê-lo como rascunho.

## Mudar a ordem

Em **Organizar capítulos**, arraste um capítulo pela alça ou pressione **Antes** ou **Depois**. Os números dos capítulos seguem a ordem. Antes de mover um capítulo publicado, pedimos confirmação, porque os leitores veem os novos números na hora.$w$),
  ('how-to-start-a-story', $w$Começar uma história e publicar um capítulo$w$, 'Guias práticos', false,
   $w$Uma história começa como rascunho privado, oculto até um capítulo ser publicado.

## Começar a história

1. Abra [Escrever](/write) e escolha **Nova história**. O formulário tem passos curtos, e **Próximo** abre o passo seguinte.
2. Dê um título e uma sinopse: algumas linhas que os leitores veem antes de abrir a história.
3. Escolha o idioma da história, uma categoria e algumas tags.
4. Escolha uma classificação. [Classificações e etiquetas](/help/how-to-ratings-and-labels) explica cada uma.
5. Escolha uma capa ou deixe a automática. [Capas e imagens](/help/how-to-covers-and-pictures) mostra as opções.
6. Escolha quem pode ler: **Pública**, **Não listada** (só quem tem o link) ou **Privada**.
7. Pressione **Criar e escrever o capítulo um**.

## Escrever e publicar o capítulo um

1. Escreva o capítulo. O rascunho é salvo enquanto você digita; antes de sair, espere aparecer “Salvo”.
2. Pressione **Publicar capítulo**, deixe **Agora** e confirme.
3. Uma história pública já aparece para os leitores. Os seguidores recebem uma notificação quando **Avisar seguidores** está ativado.

## Adicionar mais capítulos

Em [Escrever](/write), abra **Organizar capítulos** da história e escolha **Novo capítulo**. Para publicar mais tarde, veja [Programar capítulos](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Planejar uma história com o Story Atlas$w$, 'Guias práticos', false,
   $w$O Story Atlas guarda o plano de cada história ao lado dos capítulos. Só você vê.

## Abrir

1. Abra [Escrever](/write).
2. Pressione **Story Atlas** no alto e depois escolha a história.
3. Escolha uma seção da lista e comece a preencher. Tudo é salvo enquanto você digita.

## As seções

- **Visão geral**: sobre o que é a história, que tamanho deve ter e em que ponto você está.
- **Personagens**: todos os que estão na história, com notas e imagens.
- **Relações**: como os personagens estão ligados, em lista, mapa ou árvore genealógica. Adicione uma relação em um personagem, e ela aparece nos dois.
- **Mundo da história**: lugares, objetos, grupos e regras.
- **Enredo**: o plano dos capítulos, em ordem.
- **Ideias**: notas para retomar depois.
- **Divulgação**: a apresentação, um texto de contracapa e notas de lançamento.
- **Leitores**: o que os leitores podem ver.

O plano continua privado até você ativar uma área em **Leitores**; então essa área aparece junto com a história publicada. O plano de uma história vai junto quando você [baixa os seus dados](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Guardar histórias na Biblioteca$w$, 'Guias práticos', false,
   $w$A Biblioteca guarda as histórias que você lê e o ponto em que você parou.

## Salvar uma história

1. Abra a página da história e pressione **Adicionar à biblioteca**.
2. Em **Biblioteca**, escolha **Quero ler**.

O botão passa a dizer **Na biblioteca**.

## Encontrar de novo

Abra **Biblioteca** na barra de cima. Ela tem quatro abas:

- **Estantes**: as estantes que você cria.
- **Listas de leitura**: histórias separadas em **Lendo**, **Quero ler** e **Lidas**.
- **Seguindo**: os escritores, as histórias, os gêneros e as tags que você segue.
- **Histórico**: as histórias que você começou. Pressione **Continuar** para retomar do mesmo ponto.

Uma história que você abre vai sozinha para **Lendo**. Uma que você lê até o fim vai para **Lidas**.

## Criar uma estante

Uma estante reúne histórias que combinam.

1. Na página de uma história, pressione **Adicionar à biblioteca** e depois **Nova estante**.
2. Digite um nome e pressione **Criar estante**. A história entra nela.

Para adicionar outra história, abra a página dela, pressione o mesmo botão e escolha a estante.

## Escolher quem vê uma estante

Uma estante nova é privada. Abra a estante e encontre **Quem vê**. **Só você** a mantém privada. **Qualquer pessoa com o link** mostra o nome dela, as histórias e o seu nome de usuário, e ela aparece na lista do seu perfil.

As estantes são privadas até os 18 anos. A partir dos 18, você escolhe quais os outros veem.

## Renomear ou excluir uma estante

Abra a estante e pressione **Renomear** ou **Excluir estante**. Excluir a estante não exclui as histórias.

## Definir uma meta de leitura

Em **Estantes**, pressione **Definir uma meta** e escolha quantas histórias ler por mês. Uma história conta quando chega a **Lidas**. Só você vê a meta.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Escrever poemas, peças e traduções$w$, 'Guias práticos', false,
   $w$Cada capítulo tem um formato. Ele define a aparência do texto para os leitores.

## Escolher o formato

Abra um capítulo no editor. Em **Formato do texto**, escolha **Prosa**, **Peça** ou **Poema**.

## Escrever um poema

- Pressione Enter para um novo verso e Enter duas vezes para uma nova estrofe.
- Pressione Tab para recuar um verso.
- Em **Este poema**, escolha alinhar à esquerda ou ao centro e ative **Números dos versos** se os leitores precisarem deles.

Escolha a categoria **Poesia** ao começar uma história, e ela vira um livro de poemas. Um poema pode ter uma classificação mais alta que a do livro, nunca mais baixa.

## Escrever uma peça

1. Digite o nome de um personagem e pressione Enter. A linha seguinte é o que ele diz.
2. Pressione Enter de novo para o próximo nome.
3. Comece uma linha com ( para uma rubrica.

Em **Elenco**, pressione **Adicionar ao elenco** para listar os personagens. Os leitores veem o elenco na página da história.

## Traduzir uma história

Só quem escreveu a história pode adicionar uma tradução. Para traduzir, é preciso um tablet ou um computador, porque o original fica ao lado da tradução.

1. Abra as configurações da história e encontre **Idiomas e turma**. Pressione **Administrar idiomas**.
2. Em **Adicionar um idioma**, escolha o idioma, digite o título e pressione **Adicionar o idioma**.
3. Pressione **Traduzir** ao lado de um capítulo e escreva.
4. Pressione **Publicar em** com o nome do idioma. O capítulo original já precisa estar no ar.

Os leitores trocam de idioma em qualquer capítulo. As curtidas e leituras de todos os idiomas se somam em uma só história. Um capítulo sem tradução leva ao original.$w$),
  ('inbox-and-notifications', $w$Usar a Caixa de entrada e escolher notificações$w$, 'Guias práticos', false,
   $w$A Caixa de entrada reúne conversas e avisos em um só lugar. Um número ao lado de **Caixa de entrada**, na barra de cima, mostra quantos são novos.

## Encontrar o que você precisa

- **Tudo**: conversas e avisos juntos.
- **Mensagens**: conversas privadas.
- **Notificações**: respostas, comentários, novos capítulos, novos seguidores e decisões da equipe de moderação.
- **Pedidos**: primeiras mensagens de pessoas que você não segue.

Em **Notificações**, pressione **Marcar tudo como lido** quando já tiver visto tudo.

## Responder a um comentário

Abra o aviso, escreva embaixo e pressione **Responder**. A resposta vai para o capítulo, onde outros leitores a veem. Não é uma mensagem privada.

## Responder a um pedido

Pressione **Aceitar**, **Recusar** ou **Bloquear**. Quem você recusa não é avisado.

## Escolher quais e-mails receber

Abra as [Configurações](/settings#notifications) e encontre **Notificações**. Para cada tipo, escolha **Na hora**, **Resumo do dia** ou **Desativado**. O resumo do dia é um e-mail por manhã, só quando algo aconteceu. Desativar um e-mail não desativa o aviso na Caixa de entrada.

Os e-mails sobre a conta, a segurança e as mudanças legais são sempre enviados.

## E-mails sobre mensagens

Nas [Configurações](/settings#messages), abra **Privacidade e segurança** e encontre **E-mails sobre mensagens**. Esses e-mails dizem quem escreveu, nunca o que escreveu.

As horas de silêncio os seguram até a manhã. Com menos de 18 anos, as horas de silêncio estão sempre ativas e vão das 22:00 às 07:00, no horário da Romênia.$w$),
  ('join-as-a-teenager', $w$Criar uma conta na adolescência$w$, 'Comece aqui', true,
   $w$Membros abaixo da idade de consentimento digital do seu país precisam que a mãe, o pai ou o responsável legal concorde antes de poderem postar. Na Romênia, a idade é 16 anos. “Idades por país”, embaixo dos [Termos de uso](/legal/terms), lista as outras.

## Por que pedimos a data de nascimento

Ela define quais histórias você vê e quais proteções estão ativas. Nenhum outro membro a vê. Ela precisa ser verdadeira. Se tivermos dúvida, primeiro pedimos uma prova. Uma data falsa encerra a conta.

## Pedir à mãe, ao pai ou ao responsável legal

1. Digite o e-mail dessa pessoa e pressione **Enviar o e-mail**.
2. Ela abre o link e responde.
3. Depois do sim, você pode publicar, comentar, postar e mandar mensagens.

Enquanto espera, você já pode ler. A conta e os dados dela são excluídos se a resposta for não ou se não houver resposta em 14 dias. A mãe, o pai ou o responsável legal pode retirar o sim a qualquer momento, e então a conta passa a ser só de leitura.

## A verificação de idade no Reino Unido, na Austrália e no Brasil

Nesses países, a lei pede uma verificação de idade. A Didit estima a idade a partir de uma selfie, e nós nunca recebemos a foto. Até a verificação ser aprovada, você só pode ler. Sem uma verificação aprovada nem uma prova de idade, a conta é excluída depois de 14 dias.

## Quando a verificação não confere

Nunca encerramos uma conta só por causa da estimativa da selfie. Pressione **Enviar prova** e envie um documento que mostre a data de nascimento. Mostre o documento inteiro, sem nada coberto. Não tem documento? A mãe, o pai ou o responsável legal pode enviar o seu próprio documento com a certidão de nascimento. Uma pessoa verifica, em geral em até 2 dias úteis. O arquivo é excluído depois da decisão, em no máximo 30 dias.

## A data de nascimento está errada

[Escreva para nós](/contact). Os membros não podem mudá-la sozinhos. Nós a corrigimos quando tivermos certeza de que a nova data é a certa.

## Proteções para menores de 18 anos

- Adultos nunca podem mandar mensagens a quem tem menos de 16 anos.
- Aos 16 ou 17 anos, as mensagens de adultos ficam desativadas, a menos que você as ative.
- As histórias com classificação acima da sua idade ficam ocultas.
- Só membros com 18 anos ou mais podem publicar histórias com a classificação Adultos.$w$),
  ('night-mode-and-contrast', $w$Modo noturno, alto contraste e menos movimento$w$, 'Guias práticos', false,
   $w$Estas escolhas mudam a aparência do site inteiro. Elas ficam salvas na conta, por isso acompanham você em todos os dispositivos.

## Ativar o modo noturno

Pressione **Noite** no rodapé. O mesmo botão diz **Dia** quando você quiser voltar.

Para mais opções, abra as [Configurações](/settings#reading) e depois **Leitura e aparência**. Em **Modo**, escolha **Claro**, **Noturno** ou **Igual ao dispositivo**.

## Deixar o texto mais fácil de ver

No mesmo lugar, ative **Alto contraste**. As páginas ficam brancas, ou pretas à noite, com texto e bordas mais escuros de dia.

## Parar as animações

Ative **Menos movimento**. As animações param, e as páginas mudam na hora.

## Se uma opção continuar ativada

O celular ou o computador já pede mais contraste ou menos movimento, e o site segue esse pedido. Para mudar, use as configurações do dispositivo.

Para mudar a fonte e o tamanho do texto nos capítulos, veja [Configurações de leitura](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Planos e Pro grátis$w$, 'Guias práticos', false,
   $w$Há três planos: Grátis, Pro e Premium. Os pagamentos ainda não começaram, por isso todos os membros usam os recursos do Premium grátis.

## Ver o plano de uma conta

Abra as [Configurações](/settings#plan) e encontre **Plano**. Ali estão o nome do plano, por que a conta o tem e a data em que termina.

## Quem tem o Pro grátis

- Quem cria a conta com um convite tem o Pro grátis por 24 meses.
- Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses.

O Pro entra quando a conta é criada, por isso não há código para digitar.

## Comparar os planos

A [página Planos](/c/plans) mostra o que cada plano inclui.

## O que acontece com o que já está pronto

As histórias e os planos de história escritos até agora ficam e ainda podem ser editados, mesmo quando passam de um limite do plano Grátis.$w$),
  ('reporting-and-safety', $w$Denúncias e segurança$w$, 'Segurança', true,
   $w$## Denunciar algo

Toda história, capítulo, comentário e perfil tem um botão **Denunciar**. Escolha o que está errado, adicione algumas palavras se quiser e envie. Uma pessoa da nossa equipe de moderação lê cada denúncia.

Você também pode [denunciar algo sem uma conta](/report). As autoridades enviam ordens de remoção pelo mesmo formulário.

## O que acontece depois

Um moderador decide o que acontece e diz o motivo a você. Se ocultarmos ou removermos algo, quem postou recebe uma exposição de motivos e pode contestar a decisão. Você pode acompanhar as suas denúncias em [Denúncias e decisões](/my-reports).

## Se você está em perigo

Se você ou outra pessoa está em perigo agora, ligue para o número de emergência local. Na UE, é o 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Trate bem as pessoas$w$, 'Regras da comunidade', true,
   $w$Cada história aqui foi escrita por uma pessoa real. Diga o que funcionou para você e o que não funcionou, sobre a escrita, nunca sobre quem escreveu.

Nada de insultos, ameaças ou ataques em grupo. Se você não diria na cara de alguém, não poste.$w$),
  ('rules-walkthrough-2-privacy', $w$Guarde os dados pessoais para você$w$, 'Regras da comunidade', true,
   $w$Não compartilhe o seu telefone, e-mail, endereço de casa nem escola, e não peça esses dados a ninguém.

Se alguém pedir para levar a conversa para outro lugar ou para se encontrar com você, conte a um adulto de confiança e denuncie.$w$),
  ('rules-walkthrough-3-ratings', $w$As classificações põem cada história no lugar certo$w$, 'Regras da comunidade', true,
   $w$Toda história tem uma classificação: Para todos, Jovens adultos ou Adultos. Você só vê histórias com classificação para a sua idade.

Quando escrever, escolha a classificação adequada. Se a classificação de uma história parecer errada, denuncie.$w$),
  ('rules-walkthrough-4-report', $w$Denuncie ou bloqueie quando algo não parecer certo$w$, 'Regras da comunidade', true,
   $w$Toda história, comentário, post, mensagem e perfil tem **Denunciar**. A equipe de moderação lê cada denúncia, e a pessoa que você denuncia não fica sabendo quem a enviou.

**Bloquear** significa que uma pessoa não vê as histórias da outra, e quem você bloqueou não pode encontrar o seu perfil, seguir você nem mandar mensagens para você. Essa pessoa não é avisada.$w$),
  ('warnings-limits-and-appeals', $w$Alertas, limites e reclamações$w$, 'Segurança', true,
   $w$Quando algo viola as regras, uma pessoa da nossa equipe decide o que acontece. Dizemos o motivo a você, e você pode contestar a decisão. Só esperamos quando a lei nos pede, por exemplo durante uma investigação policial.

## Ver uma decisão

Abra [Denúncias e decisões](/my-reports). Cada decisão diz o que fizemos, por quê, de que regra se trata e como encontramos o conteúdo.

## O que faz uma advertência

Na maioria das regras, em geral damos primeiro um alerta. Cada violação é uma advertência, que fica na conta por 12 meses.

1. **Primeira advertência**: um alerta, e explicamos o que mudar.
2. **Segunda advertência**: um alerta e um limite por 7 dias, por exemplo sem comentários nem mensagens.
3. **Terceira advertência**: um alerta e uma suspensão por 30 dias. Você ainda pode entrar, ler, contestar a decisão e baixar os seus dados. Não pode postar, comentar nem mandar mensagens.
4. Depois de três advertências, a próxima violação encerra a conta. Você não pode abrir outra enquanto o banimento durar.

Uma violação grave pode pular etapas.

## Quando uma conta é encerrada na hora

Qualquer violação pode encerrar uma conta sem alerta. Violar a lei ou as regras de segurança sempre a encerra. Exemplos são causar dano a uma criança ou adolescente, ameaças reais, uma data de nascimento falsa e burlar uma verificação de idade. As [Regras da comunidade](/legal/guidelines) têm a lista completa.

## Contestar uma decisão

Contestar é grátis. Você tem seis meses a partir da decisão.

1. Abra [Denúncias e decisões](/my-reports) e encontre a decisão.
2. Pressione **Contestar a decisão**.
3. Escreva por que a decisão está errada e pressione **Enviar a reclamação**.

Sempre que possível, outro moderador analisa a reclamação. Escrevemos a você com o resultado e os motivos. Se erramos, desfazemos a decisão na hora.

Se você não consegue entrar, [escreva para nós](/contact).

Se você denunciou algo e não concorda com a nossa resposta, também pode contestar. [Escreva para nós](/contact) em até seis meses.

## O que nunca fazemos

A nossa equipe nunca edita as suas palavras e nunca escreve um novo título por você.$w$),
  ('writers-rights', $w$Direitos de quem escreve$w$, 'Direitos', false,
   $w$As histórias são de quem as escreve. Os [termos](/legal/terms) dizem isso por completo; aqui estão as respostas curtas.

## De quem é o que eu escrevo?

É seu. Você mantém os direitos autorais das suas histórias, poemas, ensaios, comentários, posts e imagens, e os seus direitos de autor: que o seu nome apareça como você escolher e que a sua obra seja mantida inteira.

## O que publicar aqui permite a vocês?

Só mostrar a obra aos leitores, onde você escolher. Não podemos vendê-la, imprimi-la, traduzi-la, usá-la na nossa publicidade fora do aplicativo nem dá-la a ninguém. Se um dia quisermos, primeiro pedimos a você, em separado e por escrito. Há uma exceção: se uma história for denunciada e nossa equipe de moderação não souber ler o idioma dela, uma máquina pode traduzi-la para a equipe, só para decidir sobre a denúncia. Não a usamos para treinar IA e não deixamos ninguém mais fazer isso.

## A equipe pode mudar as minhas palavras?

Não, nem se você pedir. Se parte de uma história violar a lei ou as regras, um moderador pode ocultar a história ou cortar só esse trecho, deixando “[Removido pela equipe de moderação]”, e diz o motivo a você. Você pode [contestar a decisão](/help/reporting-and-safety).

## Quem decide quem pode ler uma história?

Você. Nas **Configurações da história**, escolha **Pública**, **Não listada** (só quem tem o link) ou **Privada**.

## Posso levar as minhas histórias comigo?

Sim, a qualquer momento: [Baixar dados e histórias](/help/how-to-download-data) entrega cada história em Word e em PDF.

## Posso excluir tudo?

Sim. [Exclua a conta](/help/how-to-delete-account), e as histórias somem com ela.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'pt',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$O que é o {{productName}}?$w$, 'home', false, 0,
   $w$O {{productName}} é um site gratuito para ler e escrever histórias, poemas, peças de teatro e ensaios. Quem escreve publica um capítulo de cada vez e mantém os direitos sobre o que escreve. Quem lê comenta uma frase, conversa nos fóruns e pode ler {{classicsCount}} clássicos completos sem conta. Docentes podem abrir um espaço privado para uma turma.$w$),
  ('is-it-free', $w$O {{productName}} é grátis?$w$, 'both', false, 1,
   $w$Sim. Ler, escrever e comentar continuam grátis. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses, ou por 24 com um link de convite.$w$),
  ('who-owns-my-story', $w$De quem é uma história?$w$, 'both', false, 2,
   $w$A história é de quem a escreve. Publicar no {{productName}} só dá ao {{productName}} permissão para mostrá-la, e essa permissão acaba quando quem escreveu exclui a história. Quem escreveu também pode publicar a mesma história em qualquer outro lugar. [Termos de uso](/legal/terms)$w$),
  ('ai-training', $w$As histórias servem para treinar IA?$w$, 'both', true, 3,
   $w$Não. O {{productName}} nunca usa histórias para treinar IA e nunca as vende. O site também diz aos robôs de IA que não coletem os capítulos, como dizem os Termos de uso. [Termos de uso](/legal/terms)$w$),
  ('who-can-join', $w$Quem pode criar uma conta?$w$, 'both', true, 4,
   $w$Qualquer pessoa com a idade exigida no seu país, e a idade muda de país para país. Alguns membros mais novos também precisam do consentimento da mãe, do pai ou do responsável legal. No Reino Unido, na Austrália e no Brasil há ainda uma verificação de idade.$w$),
  ('age-check', $w$Como vocês verificam a idade?$w$, 'both', true, 5,
   $w$Você informa a data de nascimento completa ao criar a conta. Uma data falsa encerra a conta. No Reino Unido, na Austrália e no Brasil há ainda uma verificação de idade.$w$),
  ('keeping-safe', $w$Como vocês protegem as pessoas?$w$, 'both', true, 6,
   $w$Uma pessoa lê cada denúncia e explica a decisão. As classificações ocultam histórias acima da idade de quem lê. Adultos nunca podem mandar mensagens a quem tem menos de 16 anos.$w$),
  ('how-do-ads-work', $w$Tem anúncios?$w$, 'both', false, 7,
   $w$Não há anúncios agora. Se voltarem, nunca serão personalizados e nunca aparecerão em uma história nem em uma turma.$w$),
  ('class-space', $w$O que é um espaço de turma?$w$, 'both', false, 8,
   $w$É um espaço privado para uma só turma de escola. Os estudantes entram com um código do docente, e ninguém de fora da turma pode ver o espaço. Os espaços de turma nunca mostram anúncios.$w$),
  ('read-without-account', $w$Posso ler sem uma conta?$w$, 'both', false, 9,
   $w$Sim, em parte. Os clássicos abrem inteiros. As outras histórias mostram o começo de cada capítulo, e uma conta grátis abre o resto. Ela também permite comentar, seguir escritores e histórias e ter uma biblioteca.$w$),
  ('pro-and-premium', $w$O que o Pro e o Premium acrescentam?$w$, 'both', false, 10,
   $w$O Pro acrescenta mais listas de leitura, um histórico de versões mais longo e estatísticas mais completas das histórias. O Premium não tem anúncios nem limites. A leitura sem internet chega com os aplicativos. Até os planos começarem, cada membro tem todos os recursos do Premium grátis.

[Ver planos](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'pt', $w${
  "lede": "Escreva e publique histórias, poemas e ensaios online, um capítulo de cada vez. Leia de graça o que outras pessoas escrevem e milhares de clássicos.",
  "stay": {
    "note": "Tive de parar nesta frase.",
    "cards": [
      {
        "body": "{{classicsCount}} clássicos, de Machado de Assis a Eça de Queirós. Dá para ler sem conta.",
        "link": "Explorar os clássicos",
        "title": "Leia clássicos grátis"
      },
      {
        "body": "Espere o inesperado: quem lê deixa opiniões que fazem seu mundo imaginário ficar um pouco melhor.",
        "link": "Como funcionam os comentários",
        "title": "Opiniões sobre uma só frase"
      },
      {
        "body": "Os estudantes aprendem o ofício de escrever.",
        "link": "Para docentes",
        "title": "Feito para turmas"
      }
    ],
    "answer": "Obrigada! Foi a mais difícil de escrever.",
    "heading": "O que você recebe, grátis"
  },
  "steps": {
    "items": [
      {
        "body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.",
        "title": "Criar conta grátis"
      },
      {
        "body": "Receba histórias que combinam com você.",
        "title": "Escolher gêneros"
      },
      {
        "body": "Leia um ou comece o seu. Publique quando estiver pronto.",
        "title": "Ler ou escrever o primeiro capítulo"
      }
    ],
    "button": "Criar conta grátis",
    "heading": "Comece em 3 passos"
  },
  "search": {
    "title": "Leia e escreva histórias e poemas online, grátis",
    "hidden": false,
    "description": "Leia grátis histórias, poemas e clássicos online. Escreva uma história, publique capítulo por capítulo e converse sobre ela com quem lê."
  },
  "closing": {
    "body": "Tudo bem se você não sabe por onde começar. Os guias de escrita gratuitos mostram como começar uma história, escrever diálogos, terminar um capítulo e preparar o texto para publicar.",
    "heading": "Toda história começa emaranhada.",
    "primaryButton": "Começar a escrever",
    "secondaryButton": "Ler os guias de escrita"
  },
  "eyebrow": "",
  "heroNote": "Ler e escrever é grátis.",
  "factsLine": "Comentários em qualquer frase · Nenhuma IA treinada com as histórias · Conta grátis",
  "storyParts": {
    "lede": "Descubra o que o {{productName}} pode fazer.",
    "read": {
      "tab": "Ler",
      "body": "Leia onde estiver. Crie uma conta hoje, e o marcador fica na página certa.",
      "link": "Começar a ler",
      "heading": "Leia histórias grátis online, capítulo por capítulo"
    },
    "write": {
      "tab": "Escrever",
      "body": "Tem uma história guardada no bloco de notas do celular? Dê uma capa a ela e publique o primeiro capítulo. Ou compartilhe a receita secreta da sua avó.",
      "link": "Saber mais sobre escrever",
      "button": "Guardar: criar conta grátis",
      "heading": "Escreva e compartilhe suas histórias online"
    },
    "classes": {
      "tab": "Turmas",
      "body": "Quem lê e escreve desenvolve a imaginação e o vocabulário. Um espaço para docentes de línguas, oficinas de escrita e escolas.",
      "link": "Para docentes",
      "figure": "10",
      "points": [
        "Tarefas",
        "Concursos",
        "Certificados"
      ],
      "heading": "Um espaço de escrita privado para cada turma",
      "figureLabel": "pontos de turma por semana para os textos que se destacam"
    },
    "heading": "Tudo de que uma história precisa",
    "together": {
      "tab": "Comunidade",
      "body": "Alegre o dia de quem escreve. Conte do que gostou e o que pode melhorar. Nos fóruns, quem escreve troca opiniões e conversa sobre os textos em andamento.",
      "line": "A última carta era para ela.",
      "link": "Ver a Comunidade",
      "note": "Por essa eu não esperava.",
      "answer": "Obrigada! Reescrevi quatro vezes.",
      "heading": "Diga o que você pensa a quem escreve o que você ama",
      "lineRest": "As outras ela tinha lido em ordem, uma por noite, durante um ano."
    }
  },
  "headlineFirst": "Leia mais. Escreva mais.",
  "primaryButton": "Começar a escrever",
  "headlineSecond": "Converse sobre isso.",
  "secondaryButton": "Começar a ler",
  "questionsHeading": "Antes de criar a conta"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'pt',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Guias de escrita',
   'Guias curtos e práticos para escrever histórias, poemas e peças de teatro, cada um com um exercício para experimentar.'),
  ('start', 1, 'Primeiros passos',
   'Começar uma história, encontrar uma ideia e seguir em frente.'),
  ('characters', 2, 'Personagens',
   'Personagens que conquistam quem lê: o que querem, o que atrapalha e o que podem perder.'),
  ('scenes-and-structure', 3, 'Cenas e estrutura',
   'Diálogos, mostrar e contar, e cenas que fazem a história avançar.'),
  ('serial-writing', 4, 'Escrever em capítulos',
   'Capítulos lidos até o fim e finais que dão vontade de ler o próximo.'),
  ('poems-plays-non-fiction', 5, 'Poemas, teatro e não ficção',
   'Primeiros poemas, peças de teatro e histórias reais, cada texto com a sua própria forma.'),
  ('edit-and-share', 6, 'Revisar e compartilhar',
   'Revisar o próprio rascunho, e dar e receber comentários que ajudam.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'pt', given.name, given.description, given.posting_hint
from (values
  ('community', 'Comunidade', '',
   ''),
  ('writing-craft', 'A arte de escrever', '',
   ''),
  ('reading', 'Leitura', '',
   ''),
  ('introductions', 'Apresentações', 'Diga oi e conte o que escreve',
   ''),
  ('first-chapters', 'Primeiros capítulos', 'Começos e as primeiras 1.000 palavras de uma história',
   'Em Primeiros capítulos, publique no máximo 2.000 palavras por vez e diga que tipo de comentário procura.'),
  ('fantasy-and-sci-fi-openings', 'Começos de fantasia e ficção científica', '',
   ''),
  ('school-and-everyday-life', 'Escola e dia a dia', '',
   ''),
  ('long-reads', 'Textos longos (mais de 3.000 palavras)', '',
   ''),
  ('poetry-swaps', 'Troca de poemas', '',
   ''),
  ('feedback-swap', 'Troca de opiniões', 'Troquem capítulos e deem opiniões sinceras',
   ''),
  ('worldbuilding', 'Criação de mundos', 'Mapas, sistemas de magia e lugares inventados',
   ''),
  ('language-help', 'Ajuda com o idioma', 'Gramática, acentos e outros sinais, e escrita em romeno ou inglês',
   ''),
  ('book-talk', 'Conversa sobre livros', 'O que anda lendo e o que acha do livro',
   ''),
  ('school-reading-list', 'Leituras da escola', 'Para falar dos livros que a escola pede',
   ''),
  ('contests', 'Concursos', 'Concursos de escrita, ideias para escrever e desafios',
   ''),
  ('essays-and-true-stories', 'Ensaios e histórias reais', '',
   ''),
  ('essays-and-opinion', 'Ensaios e opinião', 'Ensaios pessoais, textos de opinião e como construir um argumento',
   ''),
  ('true-stories-and-memoir', 'Histórias reais e memórias', 'Escrever sobre a própria vida, a família e os lugares que se conhece',
   ''),
  ('help-and-ideas', 'Ajuda e ideias', 'Perguntas sobre o aplicativo, avisos de erros e ideias para novas funções',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'pt'
);

/* ---------- 5. The offer banner ---------- */

-- The Portuguese line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'pt', $w$Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'pt'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the Portuguese words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "O {{productName}} é uma casa gratuita para histórias, poemas, peças e não ficção. Quem escreve publica capítulo por capítulo, quem lê acompanha e conversa, e docentes abrem um espaço privado para a turma. Veja quem faz, por que existe e para onde vai.", "title": "Toda história começa", "button_label": "Seguir o fio", "showcase_alt": "Histórias no {{productName}}, embaralhadas a cada visita", "title_accent": "emaranhada."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Liberdade para criar | Histórias, poemas, peças e ensaios, de qualquer gênero e em qualquer idioma. Escreva o que só você escreveria, e fique com todos os direitos. | notebook | Foto: Nasim Keshmiri no Unsplash\nPrivacidade em primeiro lugar | Feito na Europa, com privacidade europeia. Sem anúncios que rastreiam, sem venda de dados, e as histórias dos membros nunca treinam IA. | journal | Foto: Tamika Rybinski no Unsplash\nObsessão pelo futuro | Hoje é a primeira de sete etapas. Construímos para quem você vai ser na escrita daqui a dez anos, e para os leitores que ainda não encontraram você. | road | Foto: Rafael Peier no Unsplash", "vision": "Um mundo em que qualquer pessoa pode escrever, qualquer pessoa pode ler e quem escreve fica com o que cria.", "heading": "Missão, visão e valores", "mission": "Juntar quem escreve e quem lê, em um lugar onde possam cultivar a arte da literatura.", "vision_label": "Nossa visão", "mission_label": "Nossa missão"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Uma pessoa lê cada mensagem e responde por e-mail.", "heading": "Perguntas ou ideias?", "button_label": "Fale conosco"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Se a gente consegue dizer Häagen-Dazs, também consegue dizer {{productName}}. Veja o que quer dizer. É romeno.", "quote": "Toda história começa como um emaranhado de ideias; aqui ela vira um fio que alguém pode seguir.", "heading": "O que há em um nome", "meanings": "Novelo de lã | Um ghem é um pequeno novelo de lã. Junte -otoc e ele fica ainda menor e mais macio. | yarn\nBolinha de fiapos | Um {{productName}} é uma bolinha de fiapos, daquelas que aparecem no fundo do bolso. | fluff\nGato enroscado | Um gato que dorme enroscado, feito um {{productName}}. | cat\nPágina amassada | Uma página arrancada do caderno, amassada e jogada fora. Muita escrita começa nessa página. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Eu queria ser escritor ou jornalista. Nos fóruns, desconhecidos liam meus capítulos, discutiam sobre meus personagens e esperavam o próximo. Para um adolescente na Romênia, era um mundo novo.\nAnos depois, sentei para escrever meu próprio livro e não achei nenhum lugar que fizesse tudo: escrever, planejar, encontrar leitores e conversar sobre os capítulos. E ficar com meus direitos, sem medo de que copiassem o que escrevi. Por isso comecei a construir um.\nFaço o {{productName}} para aquele garoto de 14 anos e para todo mundo que tem uma história perdida em algum lugar. Queria que as pessoas abrissem o {{productName}} no caminho do trabalho, no intervalo ou enquanto esperam alguém para um encontro, em vez de rolar notícias ruins sem parar. E que um dia dissessem: foi aqui que encontrei minha voz.", "name": "Robert", "role": "Fundador", "quote": "Comecei a escrever aos 14 anos. O lugar que me fez sentir que era possível foi um fórum de fanfics de Harry Potter.", "photo_alt": "Robert, fundador do {{productName}}, sorrindo, de óculos e com um suéter rosa, diante de um fundo verde."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "Seja qual for nossa origem, acredite cada um no que acreditar, todos queremos ser ouvidos. Venha e divida o que pensa com gente que pensa como você.", "heading": "Conheça Robert", "statement": "O {{productName}} é criado, liderado e propriedade de uma pessoa **migrante** e **LGBTQIA+**.", "fact_lines": "globe | Romeno, mora na Suécia há seis anos.\nheart | Abertamente queer. Foi voluntário no CinemaQueer, o festival de cinema queer de Estocolmo.\ncap | Estudou sociologia (Coventry), antropologia social (Estocolmo, com uma tese sobre mulheres romenas que foram morar no exterior) e mídia, democracia e direitos humanos (Linnaeus). Agora estuda gestão em Estocolmo.\nchat | Trabalhou com pessoas, cultura e comunicação interna em empresas globais, escrevendo para colegas de mais de 30 países.\nlanguages | Fala romeno, inglês, francês e espanhol. Está aprendendo sueco.", "link_label": "Robert no LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "A cada ano, menos jovens leem por prazer, e milhões de pessoas nunca aprenderam a ler. A pesquisa aponta um caminho de volta: a leitura e a escrita melhoram juntas. Por isso o {{productName}} põe as duas no mesmo lugar. Escreva um capítulo, encontre leitores e depois leia quem escreve ao seu lado.", "heading": "Por que isso importa", "numbers": "28 | pontos perdidos em leitura nos países da OCDE desde 2015, o nível mais baixo já medido pelo PISA (OCDE, 2026).\n754 mi | de adultos no mundo não sabem ler. Quase dois em cada três são mulheres (Nações Unidas, 2025).\n1 em 3 | jovens de 8 a 18 anos no Reino Unido gosta de ler, o número mais baixo em 20 anos (National Literacy Trust, 2025).\n2 → 1 | Aulas que juntam leitura e escrita melhoram as duas (Graham et al., 2018).", "sources": "OCDE, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nNações Unidas, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "O {{productName}} apoia os Objetivos de Desenvolvimento Sustentável das Nações Unidas.", "goals": "4 | Educação de qualidade | Histórias grátis, guias e espaços de turma privados ajudam os jovens a ler mais e a escrever melhor. **Metas 4.6 e 4.7:** alfabetização e aprendizagem para todos.\n5 | Igualdade de gênero | Quase dois em cada três adultos que não sabem ler são mulheres. Um lugar gratuito para ler e escrever, moderado por pessoas, ajuda a diminuir essa distância. **Meta 5.b:** tecnologia que dá poder às mulheres.\n8 | Trabalho decente e crescimento econômico | Quem escreve fica com todos os direitos, e as próximas etapas trazem trabalho pago para escritores, editores e freelancers. **Meta 8.3:** criatividade e pequenos negócios criativos.\n10 | Redução das desigualdades | Ler e escrever é grátis, em qualquer idioma, de qualquer país. Feito por um fundador migrante e queer, para pessoas que muitas vezes ficam de fora. **Meta 10.2:** inclusão de todos.\n16 | Paz, justiça e instituições eficazes | Liberdade de expressão com moderação feita por pessoas, uma redação a caminho e uma biblioteca pública gratuita no fim da estrada. **Meta 16.10:** acesso público à informação.", "intro": "Cinco dos Objetivos de Desenvolvimento Sustentável das Nações Unidas combinam com o que o {{productName}} faz todos os dias. Veja como.", "heading": "Os objetivos da ONU para os quais trabalhamos", "link_label": "Sobre os objetivos"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Veja onde estamos, o caminho até aqui e para onde vamos.", "stops": "pen | 14 anos | Um fórum de fanfics | Robert publica capítulos e desconhecidos os leem. Escrever junto com os leitores vira a ideia.\nbook | Anos depois | Um livro, e nenhum lugar só para ele | Escrita, planejamento, leitores e direitos estavam espalhados por ferramentas demais. Então ele começa a construir uma.\npin | Etapa 1 · Agora | A plataforma | Escrita, leitura, comentários, fóruns, mensagens privadas e espaços de turma, e {{classicsCount}} clássicos grátis ao lado de textos novos. Aberta a quem escreve em qualquer lugar, feita na Europa com privacidade europeia. | now\nnews | Etapa 2 | A redação | Ensaios, opinião e jornalismo ganham uma seção própria, e quem escreve manda newsletters sem revelar o e-mail pessoal.\nhands | Etapa 3 | Freelancers | Editores, tradutores e ghostwriters encontram trabalho pago com escritores, e clientes podem encomendar roteiros e peças. Uma empresa licenciada movimenta o dinheiro.\nbuilding | Etapa 4 | Editoras | As editoras procuram novos escritores e mandam propostas. Quem escreve decide, e sempre pode publicar em outro lugar.\nbookmark | Etapa 5 | Nosso próprio selo | Uma editora à qual os escritores se candidatam. Ela paga a edição, o design e o marketing de cada livro que aceita, e depois abre jornais, um país de cada vez.\ncap | Etapa 6 | O mundo acadêmico | Preprints abertos, um mural de vagas de doutorado e revistas com a própria revisão por pares.\nlibrary | Etapa 7 | Uma biblioteca gratuita | Uma organização sem fins lucrativos, separada, para uma biblioteca digital gratuita aberta a toda criança em idade escolar, uma escola de leitura e, um dia, uma universidade gratuita.", "heading": "O caminho até aqui e o que vem depois", "end_when": "Depois", "end_title": "Ainda não foi escrito", "end_words": "Ainda não sabemos o que vem depois da biblioteca. Mas alguma coisa vai vir, e você pode ajudar a fazer acontecer.", "here_label": "Estamos aqui"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | Quem escreve fica com os direitos | Cada história é de quem a escreveu. Publique em qualquer outro lugar, baixe ou exclua quando quiser.\nno_ai | As histórias nunca treinam IA | As histórias dos membros nunca são usadas para treinar IA, nem vendidas ou entregues para isso.\neye_off | Os anúncios não seguem ninguém | Os anúncios nunca são personalizados, nunca ficam dentro de uma história e nunca aparecem nos espaços de turma.\nperson_check | Quem modera são pessoas, não robôs | Uma pessoa lê cada denúncia, decide o que acontece e explica por quê.", "heading": "Nossas promessas"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "O {{productName}} foi fundado por Robert e é feito por uma equipe pequena e independente. As ideias e opiniões dos membros entram direto no que construímos a seguir.\nO {{productName}} ainda não ganha dinheiro, então toda ajuda conta. Aqui estão quatro formas de participar.", "ways": "pen | Escrever, ler e compartilhar | Publique um capítulo, deixe uma nota em uma frase de que gostou e mande uma história a um amigo. Cada leitor que fica torna possível a próxima etapa.\ncode | Oferecer o que você sabe fazer | Design, código, tradução, ilustração, marketing, moderação ou direito. Conte o que você faz e quantas horas tem, e encontramos um lugar.\nhands | Fazer uma parceria | Escolas, bibliotecas, editoras, grupos de escrita e organizações de incentivo à leitura: criem conosco um espaço de turma, um concurso ou um programa de leitura.\ncoins | Financiar a próxima etapa | Fundações, investidores-anjo e fundos de impacto que se importam com a leitura: queremos mostrar a vocês o plano das sete etapas.", "heading": "Feito por uma equipe pequena, moldado pelos membros", "button_label": "Escrever para {{contactEmail}}"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "Sobre nós: uma casa para escrever e ler", "description": "Um site gratuito de histórias, poemas, peças e não ficção, onde quem escreve fica com os direitos e quem modera são pessoas."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "Hoje o {{productName}} é um site. Os aplicativos para celular, tablet e computador vêm depois.", "title": "Os aplicativos"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "A conta criada no site também funciona nos aplicativos.", "title": "Uma só conta"}, {"body": "Tudo o que foi escrito ou salvo no site aparece nos aplicativos.", "title": "As mesmas histórias"}], "heading": "O que esperar"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Leia e escreva no navegador, a partir de hoje.", "heading": "Comece no site", "button_label": "Começar a ler"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Dê um nome, escolha uma cor e escreva as regras. Ele abre na hora.", "title": "Crie um clube do livro ou grupo de escrita online", "button_label": "Criar um espaço"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Um livro por mês, no ritmo de quem lê com mais calma.", "heading": "Clube da leitura sem pressa", "owner_name": "inkwolf", "space_rules": "Diga em que capítulo você está.\nNada de finais no título.\nNão terminou o livro? Venha assim mesmo.", "thread_lines": "Leia primeiro: como o clube funciona | inkwolf | pinned\nCapítulos 1 a 5: em quem a gente confia? | bookfox | última resposta ontem\nEu ainda estou no capítulo 2 | teo_ink | última resposta hoje"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "Um clube do livro | Um livro, um tópico por capítulo e uma regra contra spoilers. | list | Capítulos 1 a 5 ; Capítulos 6 a 10 | yellow\nUm grupo de escrita | Publique um capítulo, leia um capítulo, diga uma coisa útil. | message | Quem lê o meu esta semana? ; Leio o seu no domingo. | pink\nOs leitores de uma história | Quem escreve abre um espaço para as pessoas que seguem a história. | cover | O coro da mina de sal | green\nAjuda para moderar | Escolha quem modera e o que cada pessoa pode fazer. | checks | Responder aos pedidos ; Remover um post | sky", "heading": "Clubes do livro e grupos de escrita, cada um no seu espaço"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.", "title": "Criar conta grátis"}, {"body": "Bastam um nome, uma cor e três regras.", "title": "Criar um espaço"}, {"body": "Para aquelas duas pessoas que sempre dizem sim.", "title": "Mandar o link"}], "heading": "Comece em 3 passos"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Qualquer pessoa pode ler um espaço para membros de 16 anos ou mais. Membros com menos de 16 anos têm espaços separados, e quem é responsável por cada um escolhe quem lê.", "question": "Quem pode ler um espaço?"}, {"answer": "Quem é responsável pelo espaço decide: a entrada é na hora ou com pedido, e essa mesma pessoa escolhe quem pode publicar.", "question": "Quem pode entrar e publicar?"}, {"answer": "Sim. Qualquer membro pode criar um espaço.", "question": "É grátis?"}, {"answer": "Sim, para alguém que já modera o espaço.", "question": "Posso passar o espaço para outra pessoa?"}], "heading": "Antes de abrir a porta"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Ler | Encontrar o próximo livro | /c/read\nComunidade | Ver como funcionam os comentários | /c/together", "heading": "Mais para experimentar"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Crie um espaço e mande um link.", "heading": "Duas pessoas já são um grupo", "second_label": "Ver os fóruns"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Criar um clube do livro ou grupo de escrita online", "description": "Crie um espaço para um livro, uma série ou um grupo de escrita. Escolha quem entra e quem publica, escreva as regras e converse sobre histórias. Grátis."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Mude as porções aqui embaixo. As quantidades se ajustam sozinhas.", "title": "Escreva um livro de receitas online, uma receita de cada vez", "button_label": "Criar conta grátis", "member_button_label": "Começar um livro de receitas"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "A sopa de feijão da vovó", "ingredients": "300 | g | feijão branco seco\n2 |  | cebolas\n2 |  | cenouras\n2 | tbsp | extrato de tomate\n2 | l | água", "recipe_steps": "Deixe o feijão em água fria durante a noite e depois escorra.\nCubra com água limpa e ferva em fogo alto por 10 minutos. Escorra de novo. | 10\nJunte os legumes e a água medida. Cozinhe em fogo baixo até o feijão ficar macio. | 60\nMisture o extrato de tomate e ponha o sal no final."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "Letras grandes e cronômetros, para ler do outro lado da cozinha.", "heading": "Na cozinha, um passo de cada vez", "recipe_steps": "Deixe o feijão em água fria durante a noite e depois escorra.\nCubra com água limpa e ferva em fogo alto por 10 minutos. Escorra de novo. | 10\nJunte os legumes e a água medida. Cozinhe em fogo baixo até o feijão ficar macio. | 60 | start\nMisture o extrato de tomate e ponha o sal no final."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Os materiais, as ferramentas e as notas de segurança vêm primeiro. Objetos cortantes, calor ou produtos químicos sempre pedem uma nota de segurança.", "parts": "Materiais | Cola para madeira, um pano\nFerramentas | Chave de fenda, dois grampos de marceneiro\nSegurança | Abra uma janela enquanto a cola seca.", "title": "Consertar uma cadeira bamba", "heading": "Guias práticos, com a segurança antes do primeiro passo"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Quadros para preencher | Porções, tempos, ingredientes, passos e dicas. Não há nada para diagramar. | checks | Porções ; Ingredientes ; Passos | sky\nUma página no papel | Cada receita é impressa em uma página. Os membros podem imprimir o livro inteiro, com sumário. | list | Sopas ; Almoço de domingo ; Receitas com maçã | pink", "heading": "Um livro de receitas da família que sai da gaveta"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.", "title": "Criar conta grátis"}, {"body": "Os quadros já estão prontos.", "title": "Escolher Livro de receitas ou Guia prático"}, {"body": "Comece por aquela que sempre pedem.", "title": "Escrever uma receita"}], "heading": "Comece em 3 passos"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Comece um livro de receitas, adicione uma receita como capítulo e publique quando estiver pronta. Até lá, ela é privada.", "question": "Como faço um livro de receitas da família?"}, {"answer": "Sim. Dá para imprimir uma receita só ou o livro inteiro, com sumário.", "question": "Posso imprimir?"}, {"answer": "Sim, de 1 a 99, e as quantidades mudam junto.", "question": "Os leitores podem mudar as porções?"}, {"answer": "Não. Quem escreve a receita responde por ela, e qualquer leitor pode avisar de um erro.", "question": "Vocês testam as receitas?"}], "heading": "Antes de ir para o fogão"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Escrever | Todos os formatos em um só editor | /c/write\nPara docentes | Um guia prático como tarefa | /c/teachers", "heading": "Mais para experimentar"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Escreva a receita que todo mundo pede", "second_label": "Ver como se escreve aqui"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Escrever um livro de receitas ou guia prático online", "description": "Escreva receitas e guias práticos online, passo a passo. Os leitores mudam as porções e seguem um passo de cada vez. É grátis."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Escolas, bibliotecas, editoras e patrocinadores: contem o que têm em mente.", "title": "Trabalhe conosco"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Espaços de turma privados em que os estudantes escrevem e leem os textos uns dos outros, com um docente responsável.", "title": "Escolas"}, {"body": "Meses de escrita, ideias para escrever e concursos para leitores.", "title": "Bibliotecas e festivais"}, {"body": "Anúncios que combinam com a página, iguais para todos, nunca dentro de uma história.", "title": "Patrocinadores"}], "heading": "Com quem trabalhamos"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Uma pessoa lê cada mensagem.", "heading": "Fale com a equipe", "button_label": "Fale conosco"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "O Grátis continua grátis. O Premium está aberto a todos por enquanto. Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.", "title": "Planos Grátis, Pro e Premium.", "button_label": "Criar conta grátis", "title_accent": "Pro e Premium chegam em breve.", "member_button_label": "Voltar a ler"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Grátis | Já aberto\nLer, escrever e comentar\nParticipar de fóruns e espaços\n3 estantes de 10 histórias\nEstatísticas de 30 dias\nHistórico de versões de 14 dias\n## Pro | Em breve | Tudo do Grátis e mais:\n10 estantes, sem limite de histórias\n30 capítulos offline, quando os aplicativos saírem\nEstatísticas de 12 meses, com continuidade da leitura e países\nHistórico de versões de 30 dias\nStory Atlas para 2 séries\n## Premium | Aberto a todos os membros no período de teste | Tudo do Pro e mais:\nSem anúncios\nEstantes sem limite\nCapítulos offline sem limite\nStory Atlas para todas as séries\nHistórico completo de versões\nTodas as estatísticas, para baixar em CSV", "heading": "O que cada plano traz"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "Os anúncios estão pausados por enquanto. Quando voltarem, nunca serão personalizados.", "rows": "# Leitura\nHistórias e clássicos | Histórias novas e {{classicsCount}} clássicos | ✓ | ✓ | ✓\nEstantes | Privadas até você compartilhar | 3 estantes de 10 histórias | 10 estantes, sem limite de histórias | Sem limite\nCapítulos offline | Nos aplicativos, quando saírem | ✗ | 30 capítulos | Sem limite\nSem anúncios | Nada entre você e a próxima página | ✗ | ✗ | ✓\n# Escrita\nEscrever, publicar e conversar | Capítulos, comentários em frases, fóruns e espaços | ✓ | ✓ | ✓\nHistórico de versões | Recupere qualquer rascunho | 14 dias | 30 dias | Todas as versões\nStory Atlas | Personagens, lugares, ideias e atos ao lado do rascunho | Todas as partes, com limites | Mais espaço que no Grátis | Sem limites | Partes: Elenco, Mundo da história, Ideias, Enredo, Planos de capítulo e Página de divulgação, em todos os planos e em qualquer dispositivo. Grátis: até 5 personagens por história, 3 grupos de detalhes por personagem, 30 fichas do mundo da história, 10 ideias e 3 atos. Pro: mais de cada coisa que no Grátis e um Atlas compartilhado por série, para até 2 séries. Premium: nenhum limite em nenhuma parte e um Atlas compartilhado para cada série. Nada do que já foi criado é excluído quando um limite passa a valer.\nAtlas da série | Um mundo em comum para todos os livros de uma série | ✗ | 2 séries | Todas as séries\nOcultar uma história dos buscadores | Quem lê no {{productName}} ainda a encontra | ✗ | ✗ | ✓\n# Leitores e estatísticas\nTotais desde o capítulo 1 | Leituras, curtidas e comentários de cada história | ✓ | ✓ | ✓\nEstatísticas da história | Quais capítulos prendem quem lê | 30 dias | 12 meses | Todas as estatísticas, todo o período\nContinuidade da leitura e países | Onde os leitores param e de onde são | ✗ | ✓ | ✓\nCurtidas e comentários por 100 leituras | Uma comparação justa entre capítulos curtos e longos | ✗ | ✓ | ✓\nBaixar as estatísticas em CSV | Todos os números, em uma planilha | ✗ | ✗ | ✓", "columns": "Grátis | Já aberto\nPro | Em breve\nPremium | Aberto a todos os membros no período de teste", "heading": "Os planos lado a lado"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "O Premium é grátis até os planos abrirem. Ninguém paga sem escolher pagar.", "heading": "Tudo está aberto no período de teste"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "Os preços ainda não foram definidos, e ninguém paga agora. O {{productName}} publica os preços antes de qualquer plano começar.", "question": "Quanto vão custar o Pro e o Premium?"}, {"answer": "Cada membro continua no Grátis ou escolhe um plano. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses, ou por 24 com um link de convite.", "question": "O que acontece quando o período de teste acaba?"}, {"answer": "Não. Os estudantes de uma escola com espaço de turma têm o Premium de graça.", "question": "Os estudantes pagam?"}], "heading": "Antes de escolher"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Experimente tudo agora", "button_label": "Criar conta grátis"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "Planos Grátis, Pro e Premium", "description": "Compare os planos Grátis, Pro e Premium. Ler e escrever continua grátis. Pro e Premium chegam em breve, e cada membro tem o Premium no período de teste."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Digite um nome, aperte Enter e escreva a fala.", "title": "Escreva uma peça de teatro online. A formatação se faz sozinha.", "button_label": "Criar conta grátis", "member_button_label": "Começar uma história"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(O poço de um elevador. Duas lanternas.)\nMARA: Foi você?\nTEO: Eu ia perguntar a mesma coisa.\n(O elevador para no meio do caminho.)\nMARA: Então quem está cantando?", "heading": "Experimente o formato de teatro", "typed_label": "Digitado ou colado", "readers_label": "O que os leitores veem"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Mude o nome no elenco, e ele muda também nas falas da cena aberta.", "name": "Mara", "scene": "Mara: Foi você?\nTeo: Eu ia perguntar a mesma coisa.\n(O elevador para no meio do caminho.)\nMara: Então quem está cantando?", "heading": "Mude o nome de um personagem uma vez só", "field_label": "Nome no elenco"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "Um elenco | Até 60 personagens, cada um com uma linha que diz quem é. | list | Mara, conta tudo nos dedos ; Teo, nunca sussurra\nOs nomes se completam sozinhos | Digite uma letra e escolha no elenco. | pick | M ; Mara ; Sra. Dobre\nRubricas | Comece com um parêntese. O texto fica em itálico. | direction | (As luzes se apagam.)\nUm plano em atos | O Story Atlas guarda os atos e quem está em cada cena. | list | Ato 1, três cenas ; Ato 2, duas cenas", "heading": "Um formato feito para o palco"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.", "title": "Criar conta grátis"}, {"body": "O editor abre no formato de teatro.", "title": "Escolher Peças"}, {"body": "Duas pessoas e um problema bastam.", "title": "Escrever a primeira cena"}], "heading": "Comece em 3 passos"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Sim. Se cada fala começa com um nome e dois-pontos, os nomes e as falas vão para o lugar certo.", "question": "Posso colar uma peça já escrita?"}, {"answer": "Sim. A biblioteca tem peças clássicas que dá para ler sem conta.", "question": "Também posso ler peças aqui?"}, {"answer": "Ainda não. Cada peça é escrita por uma pessoa só.", "question": "Dá para escrever a peça a quatro mãos?"}, {"answer": "Não. O formato é feito para o palco.", "question": "Serve para roteiros de cinema?"}], "heading": "Antes de a cortina subir"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Escrever | Todos os formatos em um só editor | /c/write\nStory Atlas | Planejar o elenco e o enredo | /c/story-atlas", "heading": "Mais para experimentar"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Escreva a primeira cena", "second_label": "Ler uma peça clássica"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Escrever uma peça de teatro online, já formatada", "description": "Escreva uma peça de teatro online. Digite um nome, aperte Enter e escreva a fala. O elenco e o formato de roteiro já vêm prontos, grátis."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Pare em qualquer frase. Continue dali amanhã.", "title": "Leia histórias online, grátis. Para a ida e para a volta.", "button_label": "Começar a ler"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Clique em uma frase para mudar o marcador de lugar.", "heading": "Dom Casmurro, de Machado de Assis", "link_label": "Ler o capítulo 1", "chapter_path": "/s/dom-casmurro-0oxke2/i4xifjt7", "passage_lines": "Uma noite destas, vindo da cidade para o Engenho Novo,\nencontrei no trem da Central um rapaz aqui do bairro,\nque eu conheço de vista e de chapéo.\nComprimentou-me, sentou-se ao pé de mim, falou da lua e dos ministros, e acabou recitando-me versos.\nA viagem era curta, e os versos pôde ser que não fossem inteiramente maus."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "As histórias mais lidas da semana"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} clássicos, e em cada um dizemos de onde vem o texto. Não é preciso ter conta.", "heading": "Livros clássicos grátis, no idioma em que foram escritos", "link_label": "Explorar os clássicos", "classic_lines": "pt | Português | Uma noite destas, vindo da cidade para o Engenho Novo, encontrei no trem da Central um rapaz aqui do bairro, que eu conheço de vista e de chapéo. | Dom Casmurro, Machado de Assis\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta.... — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "O próximo capítulo vem até você | Siga uma história e receba uma notificação a cada capítulo novo. | message | Saiu o capítulo 2 ; O coro da mina de sal | pink\nEscolha um clima | Busque por clima, gênero, idioma ou tamanho. | tags | Alto-astral ; Triste ; Assustadora ; Sombria ; Esperançosa ; Aconchegante ; Engraçada ; Romântica ; Tensa | green\nGuarde livros em uma estante | Dê um nome, encha de livros, compartilhe ou deixe só para você. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nModo noturno com hora marcada | Entre os dois horários que você escolher, os capítulos abrem em fundo preto. | clock | 22:00 ; até as 07:00 | sky", "heading": "Feito para viagens curtas"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Histórias concluídas"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Sim. Os clássicos abrem inteiros sem conta. Das outras histórias, dá para ver o começo de cada capítulo, e uma conta grátis abre o resto.", "question": "Posso ler histórias sem conta?"}, {"answer": "Sim. No {{productName}}, dá para ler de graça todos os clássicos e todas as histórias.", "question": "Os livros clássicos são grátis?"}, {"answer": "Sim, no navegador do celular. A conta lembra a frase em todos os dispositivos.", "question": "Posso ler no celular?"}, {"answer": "Não, o {{productName}} não mostra anúncios agora. Se eles voltarem, nunca serão personalizados e nunca vão aparecer em uma história.", "question": "Tem anúncios?"}, {"answer": "Uma história com classificação acima da idade de um membro fica oculta para essa conta. Qualquer leitor pode denunciar um capítulo, e uma pessoa lê cada denúncia.", "question": "Como o {{productName}} protege os leitores mais jovens?"}], "heading": "Antes de começar"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Comunidade | Ver o que os leitores dizem de uma frase | /c/together\nClubes do livro | Ler um livro em grupo | /c/book-clubs", "heading": "Mais para experimentar"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Os clássicos não pedem conta. Crie uma conta para seguir histórias.", "heading": "Encontre algo para a viagem de amanhã", "second_label": "Criar conta grátis"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Ler histórias e clássicos grátis online", "description": "Leia histórias e livros clássicos grátis online, um capítulo de cada vez. Com uma conta grátis, você continua de onde parou. Os clássicos não pedem conta."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "O Story Atlas guarda o plano ao lado dos capítulos: quem é cada personagem, o que liga uns aos outros e o que acontece, e quando.", "title": "Planeje os personagens, os lugares e o enredo", "button_label": "Criar conta grátis", "member_button_label": "Abrir o Story Atlas"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Sra. Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Sra. Dobre\nSra. Dobre | custom | Ilie Pavel | sabe a verdade sobre", "areas": "Personagens | 10\nRelações | 11\nMundo da história | 11\nEnredo | 16\nIdeias | 6", "people": "Ana Pavel | avó\nIon Pavel | ex-mineiro\nIlie Pavel | a décima quinta voz\nMihai Rus | motorista de ônibus\nElena Rus | enfermeira\nMara Rus | protagonista | protagonist\nTeo Stan | melhor amigo\nBianca Ene | pastilhas para a garganta\nSra. Dobre | regente do coro\nCorina Lup | primeira soprano", "heading": "Story Atlas: O coro da mina de sal", "cast_lines": "Mara Rus | Conta tudo nos dedos, canta contralto\nTeo Stan | Melhor amigo, nunca sussurra\nSra. Dobre | Rege o coro, guarda o livro de registro\nIlie Pavel | A décima quinta voz\nElena Rus | A mãe de Mara, enfermeira", "entry_text": "O ar fica a doze graus o ano todo. O som vai longe: uma nota cantada junto à parede do fundo volta quase três segundos depois. É assim que Mara ouve pela primeira vez a décima quinta voz.", "idea_lines": "question | Mara Rus | Mara erra a conta alguma vez?\nidea | a mina de sal | O eco é mais curto quando Ilie está na sala.\ntodo | o elevador | Conferir o horário do elevador em 1974.\ndecision | Sra. Dobre | A Sra. Dobre sabia. Revelar no capítulo 15. | done", "sheet_role": "Protagonista · narra 10 capítulos", "rules_label": "Regras a respeitar", "sheet_lines": "appearance | Baixinha, com um cachecol verde que nunca tira debaixo da terra.\nvoice | Conta em voz baixa. Bate duas vezes no corrimão do elevador.\nwants | Provar que a décima quinta criança existe.\nsecrets | No capítulo 9, arrancou uma página do livro de registro.", "world_names": "A mina de sal\nA sala do coro\nO elevador\nO coro das quintas-feiras\nA inundação de 1974\nA décima quinta voz: as regras", "world_rules": "No elevador cabem oito crianças, por isso ele faz duas viagens.\nAbaixo da bilheteria, os telefones ficam sem sinal.", "act_chapters": "Ato 1 · Quinze | 1 | Quinze | Mara Rus | 2400 | published\nAto 1 · Quinze | 2 | O menino do suéter cinza | Mara Rus | 1980 | published\nAto 1 · Quinze | 3 | Mara faz perguntas | Mara Rus | 2500 | published\nAto 2 · A busca | 6 | As fotos dos turistas | Mara Rus | 2200 | published\nAto 2 · A busca | 8 | O elevador para no meio do caminho | Sra. Dobre | 2520 | published\nAto 3 · O décimo quinto nome | 14 | O livro de registro | Mara Rus | 1840 | published\nAto 3 · O décimo quinto nome | 16 | Primavera | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "O plano é privado até você abrir uma parte para os leitores. A partir daí, cada personagem aparece desde o capítulo que você escolher.", "title": "O que os leitores veem", "heading": "Compartilhe o plano sem contar o final", "story_name": "O coro da mina de sal", "shared_cast": "Mara Rus | Conta tudo nos dedos, canta contralto | 1\nTeo Stan | Melhor amigo, nunca sussurra | 1\nElena Rus | A mãe de Mara, enfermeira | 3\nSra. Dobre | Rege o coro, guarda o livro de registro | 9", "reached_label": "Para quem já leu até o:"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Ligue um nome à página dele | Escreva um nome entre colchetes duplos e ele vira um link. | link | [[Mara Rus]] erra alguma vez? ; Digitado assim: [[Mara Rus]] | pink\nBusque no plano inteiro | Personagens, lugares, capítulos, cenas e notas. | search | elevador ; O elevador ; Mundo da história ; O elevador para no meio do caminho ; Capítulo 8 | green\nUm só Atlas para a série inteira | Os livros compartilham personagens e lugares. | series | Livro 1 ; Livro 2 ; Livro 3 | yellow\nLeve o plano em PDF | Escolha as partes que quer baixar. | checks | Personagens ; Mundo da história ; Enredo ; Ideias | sky", "heading": "Personagens, lugares e enredo, ligados entre si"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.", "title": "Criar conta grátis"}, {"body": "O Atlas abre junto com ela.", "title": "Dar um título à história"}, {"body": "Basta um nome. O resto pode esperar.", "title": "Adicionar o primeiro personagem"}], "heading": "Comece em 3 passos"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[Como funciona o Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Dê a cada um uma página no Story Atlas: aparência, voz, desejos e segredos. O mapa de relações e a árvore genealógica mostram o que os liga.", "question": "Como faço para não me perder com tantos personagens?"}, {"answer": "Só as partes que você abre para eles, e só até o capítulo a que chegaram. Um personagem ou um lugar pode continuar privado.", "question": "Os leitores podem ver o plano?"}, {"answer": "Sim. Até os planos começarem, cada membro usa o Atlas inteiro de graça.", "question": "O Story Atlas é grátis?"}], "heading": "Antes de começar a planejar"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Escrever | Experimentar o editor | /c/write\nGuias de escrita | Como criar um personagem | /guides", "heading": "Mais para experimentar"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Comece com um só nome", "second_label": "Ver um Atlas pronto"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Story Atlas: planeje uma história e os personagens", "description": "Planeje uma história em um só lugar: personagens, relações, lugares, enredo e ideias. O plano é privado até você abrir uma parte para os leitores."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Os estudantes escrevem, leem uns aos outros e comentam frase por frase. Só a turma entra.", "title": "Escrita criativa para escolas, em um espaço privado", "button_label": "Criar um espaço de turma"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Escrita criativa", "task_due": "Prazo: sexta-feira, 23:59", "room_meta": "Privado · 24 estudantes", "task_title": "Uma história de fantasma em 500 palavras", "student_lines": "Lia Musgo | Entregou na terça-feira\nTinta & Hera | Rascunho, 640 palavras\nTeo Vale | Entregou na segunda-feira", "task_reminder": "Lembrete na quinta-feira"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Abra um espaço de turma e distribua o código. Os estudantes entram com ele.", "title": "Prepare a turma"}, {"body": "Uma proposta, um prazo e um lembrete na véspera.", "title": "Passe a primeira tarefa"}, {"body": "Cada estudante comenta uma frase de alguém da turma e dá pontos de turma. Sem ranking.", "title": "Faça a turma trocar opiniões"}, {"body": "Para quem terminou, ou para um concurso da turma.", "title": "Imprima os certificados"}], "heading": "Tarefas de escrita para as primeiras quatro semanas"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Cada estudante tem 10 pontos por semana e dá de 1 a 3 ao capítulo de alguém da turma. Quem escreveu vê os pontos e o recado, nunca quem mandou. Quem dá a aula ativa os pontos.", "heading": "Pontos de turma para os textos que se destacam", "point_lines": "A casa número 0 | Lia Musgo | 2\nUm fantasma educado | Teo Vale | 1\nTarefa à meia-noite | Tinta & Hera | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Escolha uma cor, uma estampa e o selo: o nosso gato ou o brasão da escola. O certificado mostra o pseudônimo. Docentes podem digitar os nomes reais para as cópias impressas, e o {{productName}} nunca os guarda.", "heading": "Certificados para os estudantes, com a cara da escola", "class_name": "Escrita criativa", "person_name": "Lia Musgo", "teacher_name": "Clara Rios", "programme_name": "o concurso de histórias de fantasma"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Por escola. Escreva para nós e peça um orçamento.", "title": "Preço"}, {"body": "Nenhum nome real. Guardamos um nome de usuário, um e-mail e uma data de nascimento, na UE, na Irlanda.", "title": "Dados dos estudantes"}, {"body": "Nenhum nos espaços de turma.", "title": "Anúncios"}, {"body": "Cada estudante informa a data de nascimento. A mãe, o pai ou o responsável legal dá o consentimento onde a lei pede.", "title": "Idade e consentimento"}, {"body": "Aberto a escolas do mundo todo.", "title": "Países"}], "heading": "O que a direção da escola pergunta primeiro"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "Quem dá a aula e os estudantes daquela turma. A nossa equipe de moderação pode abrir a turma para tratar uma denúncia. Os buscadores não têm acesso.", "question": "Quem pode ver o que os estudantes escrevem?"}, {"answer": "Com o código ou o link que recebem de quem dá a aula. Dá para criar um código novo a qualquer momento, e o antigo para de funcionar.", "question": "Como os estudantes entram em uma turma?"}, {"answer": "Não. Toda escola, pública ou particular, paga uma licença pelos espaços de turma. A licença mantém os anúncios fora da turma. Os dados dos estudantes nunca são vendidos.", "question": "É grátis para escolas?"}], "heading": "Antes da primeira aula"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Escrever | O editor que os estudantes usam | /c/write\nPeças | Uma peça para o grupo de teatro | /c/plays", "heading": "Mais para experimentar"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Diga qual é a escola e quantas são as turmas.", "heading": "Crie um espaço de turma", "button_label": "Escreva para nós"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Escrita criativa para turmas, em um espaço privado", "description": "Um espaço de escrita privado para cada turma, tarefas com prazo, concursos sem ranking e certificados. Sem anúncios nos espaços de turma."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Clique em uma frase para ver o que os leitores disseram dela.", "title": "Uma comunidade de escrita que conversa sobre histórias, frase por frase", "button_label": "Criar conta grátis", "member_button_label": "Ver os fóruns"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Ainda não há comentários aqui.", "heading": "O coro da mina de sal, capítulo 1", "talk_lines": "# Mara contou as vozes de novo.\n@bookfox | Ela conta quando está com medo. Belo detalhe.\n> @inkwolf · escreve a história | Ela aprendeu com a avó.\n# Catorze.\n# Então, lá do fundo da mina, mais uma. | open\n@teo_ink | Esta eu li duas vezes.\n@bookfox | É o Ilie? Diz que é o Ilie.\n> @inkwolf · escreve a história | O capítulo 3 sabe.\n# Ninguém olhou para trás.\n@teo_ink | Quatro palavras, e tive que largar a xícara."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "Os fóruns são abertos a todos. Um espaço é o canto de um grupo, com regras próprias.", "heading": "Fóruns e espaços para quem escreve", "left_link": "Ver os fóruns | /forums", "left_intro": "Por exemplo, sobre isto:", "left_lines": "Troca: dois capítulos por dois capítulos | Opiniões\nUm vilão que acha que tem razão | Técnicas de escrita\nO que você lê a caminho do trabalho? | Leitura", "left_title": "Converse nos fóruns", "right_link": "Ver como funcionam os espaços | /spaces", "right_intro": "Um espaço pode ser sobre:", "right_lines": "Uma história | Com os leitores dela, um capítulo de cada vez\nUm gênero | Fantasia, policial, cartas de amor\nUm hábito | Um poema toda terça-feira", "right_title": "Crie um espaço"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "Em uma única frase | Os leitores comentam as palavras exatas, não só o final. | message | “… mais uma.” ; 3 comentários | yellow\nMensagens, do seu jeito | Você escolhe quem pode escrever para você: todos, as pessoas que segue ou ninguém. | tags | Todos ; As pessoas que eu sigo ; Ninguém | sky\nBloqueie uma pessoa | Uma pessoa bloqueada não pode comentar nem escrever para você. | lock | Pessoa bloqueada | green\nUma pessoa lê cada denúncia | Não é preciso ter conta para denunciar. | flag | Denunciar | pink", "heading": "Opiniões que ajudam no próximo capítulo"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.", "title": "Criar conta grátis"}, {"body": "Uma história, um fórum ou um espaço.", "title": "Escolher um lugar"}, {"body": "Uma frase sobre uma frase já basta.", "title": "Publicar o primeiro comentário"}], "heading": "Comece em 3 passos"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "Nas frases de um capítulo publicado e nos fóruns, onde quem escreve pode trocar capítulos.", "question": "Onde recebo opiniões sobre o que escrevo?"}, {"answer": "Qualquer pessoa que tenha conta e possa abrir a história. Quem escreve pode desativar os comentários.", "question": "Quem pode comentar uma história?"}, {"answer": "Você escolhe quem pode escrever para você: todos, as pessoas que segue ou ninguém. Adultos nunca podem mandar mensagens a menores de 16 anos. Aos 16 e 17 anos, as mensagens de adultos ficam desativadas até você ativá-las.", "question": "Quem pode me mandar mensagens?"}, {"answer": "A nossa equipe e quem modera cada espaço. Uma pessoa lê cada denúncia. Nenhuma máquina filtra o que as pessoas escrevem.", "question": "Quem faz a moderação?"}], "heading": "Antes de participar"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Clubes do livro | Criar um grupo | /c/book-clubs\nEscrever | Publicar um primeiro capítulo | /c/write", "heading": "Mais para experimentar"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Comece pela frase que não sai da sua cabeça.", "heading": "Entre na conversa", "second_label": "Ver os fóruns"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Comunidade de escrita online, com opiniões de leitores", "description": "Entre em uma comunidade de escrita. Comente uma única frase, troque opiniões nos fóruns e crie um espaço. Uma pessoa lê cada denúncia."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Vá em frente, escreva qualquer coisa. Nada é salvo até você criar uma conta.", "intro": "Encontre quem quer ler. Os leitores seguem a história e comentam as frases de que gostam.", "title": "Escreva histórias online, um capítulo de cada vez", "button_label": "Criar conta grátis", "member_button_label": "Começar uma história"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Experimente o editor", "button_label": "Guardar o texto: criar conta grátis"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Um parágrafo, três passos.", "note": "Li duas vezes no ônibus.", "heading": "Das notas do celular ao primeiro capítulo", "note_by": "@bookfox", "passage": "Mara contou as vozes de novo. Catorze. Então, lá do fundo da mina, mais uma.", "highlight": "Então, lá do fundo da mina, mais uma.", "notes_meta": "Notas · 23:14", "notes_label": "Nas notas do celular", "editor_label": "No editor", "editor_title": "Quinze", "published_label": "Publicado, com um comentário", "published_title": "O coro da mina de sal · Capítulo 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "No Story Atlas, os personagens, os lugares, o enredo e as ideias ficam ao lado dos capítulos. Tudo é privado até você abrir uma parte para os leitores.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Sra. Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Sra. Dobre\nSra. Dobre | custom | Ilie Pavel | sabe a verdade sobre", "areas": "Personagens | 10\nRelações | 11\nMundo da história | 11\nEnredo | 16\nIdeias | 6", "people": "Ana Pavel | avó\nIon Pavel | ex-mineiro\nIlie Pavel | a décima quinta voz\nMihai Rus | motorista de ônibus\nElena Rus | enfermeira\nMara Rus | protagonista | protagonist\nTeo Stan | melhor amigo\nBianca Ene | pastilhas para a garganta\nSra. Dobre | regente do coro\nCorina Lup | primeira soprano", "heading": "Não perca nenhum personagem de vista", "link_label": "Ver o Story Atlas"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Todas as histórias em um perfil | Com um só pseudônimo. Os rascunhos são privados. | cover | O coro da mina de sal | sky\nLeitores que voltam | Quem segue você recebe cada capítulo novo. | message | Saiu o capítulo 2 ; O coro da mina de sal | pink\nNada se perde | O texto é salvo enquanto você escreve, em todos os dispositivos. | devices | Salvo ; Salvo ; Salvo | green\nTodos os direitos ficam com quem escreve | Não vendemos as histórias nem treinamos IA com elas. | byline | Escrito por ; você | yellow", "heading": "O que você tem desde o primeiro capítulo"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Com Google, Microsoft, Discord ou um e-mail. A idade mínima muda de país para país.", "title": "Criar conta grátis"}, {"body": "A capa aparece sozinha.", "title": "Dar um título à história"}, {"body": "Publique hoje ou deixe só para você.", "title": "Escrever o primeiro capítulo"}], "heading": "Comece em 3 passos"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Sim, escrever no {{productName}} é grátis. Até os planos começarem, cada membro também tem o Premium de graça. [Ver os planos](/c/plans)", "question": "Escrever é grátis?"}, {"answer": "A história é de quem a escreveu. O {{productName}} só pode mostrá-la, e só até essa pessoa a excluir. [Termos de uso](/legal/terms)", "question": "De quem é a história?"}, {"answer": "Qualquer pessoa com a idade que a classificação da história pede. Sem conta, dá para ver o começo de cada capítulo. As histórias com a classificação Adultos são fechadas para membros com menos de 18 anos.", "question": "Quem pode ler?"}], "heading": "Antes de começar"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Ter à mão os personagens e os lugares | /c/story-atlas\nPeças | Escrever uma cena já formatada | /c/plays\nLivros de receitas | Receitas e guias práticos, passo a passo | /c/cookbooks", "heading": "Mais para experimentar"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Publique o primeiro capítulo", "second_label": "Ler os guias de escrita"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Escrever e publicar histórias online, grátis", "description": "Escreva histórias, poemas e ensaios online, grátis, um capítulo de cada vez. Tudo é salvo na hora. O Story Atlas lembra cada personagem e cada lugar."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "O Grátis continua grátis. O Premium está aberto a todos por enquanto. Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.", "title": "Planos Grátis, Pro e Premium.", "button_label": "Criar conta grátis", "title_accent": "Pro e Premium chegam em breve.", "member_button_label": "Voltar a ler"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "Os preços ainda não foram definidos, e ninguém paga agora. O {{productName}} publica os preços antes de qualquer plano começar.", "question": "Quanto vão custar o Pro e o Premium?"}, {"answer": "Cada membro continua no Grátis ou escolhe um plano. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses, ou por 24 com um link de convite.", "question": "O que acontece quando o período de teste acaba?"}, {"answer": "Não. Os estudantes de uma escola com espaço de turma têm o Premium de graça.", "question": "Os estudantes pagam?"}], "heading": "Antes de escolher"}');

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
             else blocks.block || jsonb_build_object('pt', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('pt', search_words.words)) end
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
