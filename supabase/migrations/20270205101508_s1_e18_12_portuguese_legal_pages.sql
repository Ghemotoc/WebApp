/*
 * Migration: the five legal pages in Portuguese: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-12).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until Portuguese opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages pt, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/677-portuguese-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'pt', $legal_text$Termos de uso$legal_text$,
  $legal_text$## Em resumo

- Este é o contrato entre você e {{operatorName}}, o fundador que mantém o {{productName}}.
- Informe sua data de nascimento verdadeira ao criar a conta. Se ela se mostrar falsa, encerramos a conta.
- O que você escreve continua seu. Você nos dá uma permissão limitada e gratuita para mostrá-lo, que acaba quando você o exclui. Nunca o usamos para treinar IA.
- Classifique suas histórias com honestidade e siga as Regras da comunidade.
- Uma pessoa lê cada denúncia. Podemos ocultar ou limitar conteúdo ou remover uma parte ilegal, mas nunca mudamos suas palavras, e sempre dizemos por quê.
- Você pode contestar qualquer decisão, e mantém todos os direitos que a lei dá a você como consumidor.

## No que acreditamos

O que se escreve é de quem escreveu. No {{productName}}, qualquer pessoa pode escrever, ser lida e conversar sobre histórias. Ninguém precisa abrir mão da própria obra, ser rastreado ou se sentir inseguro para isso. Estes termos dizem o que fazemos, o que nunca fazemos e o que pedimos a você.

## 1. Este contrato

**Em resumo**

- Estes termos, o Aviso de privacidade e as Regras da comunidade são um só contrato.
- Você os aceita quando cria uma conta. Quem visita o site e só lê aceita as partes sobre o uso do site.

**Texto completo**

Estes termos são o contrato entre você e {{operatorName}} (“nós”), que mantém o {{productName}} como pessoa física. Se uma empresa assumir o {{productName}} no futuro, avisaremos você antes que isso aconteça. O contrato passa então para a empresa, nos mesmos termos. Nossos dados de contato estão na página de contato.

O Aviso de privacidade e as Regras da comunidade fazem parte deste contrato. Alguns recursos têm regras próprias, por exemplo um concurso ou um espaço de turma. Mostramos essas regras antes de você usar o recurso. Elas se somam a estes termos. Nunca tiram um direito que estes termos dão a você.

Se você lê o {{productName}} sem conta, as seções 6, 7, 8 e 16 também valem para você.

## 2. Quem pode criar conta

**Em resumo**

- A idade mínima para criar conta depende do país em que você mora. A lista “Idades por país”, abaixo destes termos, mostra qual é.
- Pedimos sua data de nascimento completa. Ela tem de ser verdadeira. Ninguém mais no {{productName}} a vê.
- No Reino Unido, na Austrália e no Brasil, a Didit também verifica sua idade quando você cria a conta. Só guardamos o resultado.
- Se sua data de nascimento se mostrar falsa, encerramos a conta.
- Se você ainda não tem a idade de consentimento digital do seu país (16 anos na Romênia), sua mãe, seu pai ou seu responsável legal também precisa dizer sim.

**Texto completo**

Idade. A idade mínima para criar conta depende do país em que você mora. “Idades por país”, abaixo destes termos, lista todas as regras que aplicamos. Se você ainda não tem a idade mínima, não pode criar conta, e não guardamos nada do que digitou. Você pode tentar de novo quando tiver a idade.

Seu país. Não perguntamos em que país você mora. Nós o identificamos pela sua conexão quando você cria a conta. Depois aplicamos à sua conta as regras desse país. Se você se mudar, ou se identificamos o país errado, avise pelo Fale conosco.

Não esconda onde você está ao criar a conta, por exemplo com uma VPN. Se fizer isso, podemos aplicar as regras do país errado. Essa responsabilidade é sua, não nossa. Você ainda precisa seguir as regras de idade do país em que mora. Podemos encerrar sua conta se descobrirmos que você escondeu onde estava, com uma VPN ou de outra forma.

Fora do Reino Unido, da Austrália e do Brasil, é pela sua data de nascimento que sabemos sua idade. As proteções para menores de 18 anos, nestes termos e nas Regras da comunidade, valem a partir da data que você informa.

Sua data de nascimento. Quando você cria a conta, pedimos sua data de nascimento completa. Nós a usamos para aplicar as regras de idade no dia certo. Essas regras decidem:

- quais histórias você pode ver;
- quando valem as proteções para menores de 18 anos;
- se a mãe, o pai ou o responsável legal precisa concordar, onde seu país exige.

Ninguém mais no {{productName}} pode ver sua data de nascimento, sua idade ou o resultado de uma verificação. Você não pode mudar sua data de nascimento por conta própria. Se você errou, escreva para nós. Nós a corrigimos quando tivermos certeza de que a nova data está certa.

Sua data de nascimento precisa ser verdadeira. Uma data de nascimento falsa viola estes termos. Às vezes temos bons motivos para achar que uma data é falsa, por exemplo por causa de:

- uma denúncia;
- algo que você publicou;
- algo que você nos contou.

Podemos então pedir uma prova de idade, e uma pessoa da nossa equipe a verifica. Enquanto verificamos, você só pode ler. Encerramos a conta se a data era falsa, ou se você não enviar a prova de idade em até 14 dias. Valem então as regras de encerramento da seção 15. Se você enviar a prova mais tarde e ela mostrar que a data era verdadeira, abrimos a conta de novo.

Você é mãe, pai ou responsável legal? Se acha que seu filho ou sua filha criou conta com uma data de nascimento falsa, escreva para nós e vamos agir.

A verificação de idade no Reino Unido, na Austrália e no Brasil. A lei desses países pede que as plataformas verifiquem a idade de verdade. Por isso, se você cria a conta em um deles, a Didit verifica sua idade no cadastro. Você tira uma selfie rápida na página da Didit. A Didit estima sua idade a partir dela.

Guardamos só o resultado (por exemplo, “18 anos ou mais”), como a verificação foi feita e quando. Nunca recebemos a foto. Até uma verificação dar certo, você só pode ler.

Às vezes a estimativa não bate com a data de nascimento que você informou. Nunca encerramos uma conta só por causa da estimativa. Abrimos um pedido de ajuda e pedimos uma prova de idade. Envie o documento inteiro, não uma cópia coberta ou cortada. Uma pessoa da nossa equipe o verifica. O Aviso de privacidade explica isso em “Prova de idade”.

Excluímos a conta se nenhuma verificação der certo em 14 dias e você não tiver enviado a prova de idade. Se você escreveu algo no {{productName}}, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Podemos incluir a verificação em mais países quando a lei deles exigir. Avisaremos antes os membros de lá.

Os 14 dias da verificação de idade começam quando você cria a conta. Eles recomeçam se você se mudar para um país em que a lei pede a verificação, ou quando pedimos uma prova de idade. Se a mãe, o pai ou o responsável legal for enviar a prova, esperamos até o link dessa pessoa vencer.

Se você ainda não tem a idade de consentimento digital do seu país. Em todo país há uma idade abaixo da qual a mãe, o pai ou o responsável legal também precisa dizer sim. É 16 anos na Romênia, 13 no Reino Unido e 14 em Quebec. É 16 em qualquer país que nossa tabela não lista.

Você nos dá o e-mail da sua mãe, do seu pai ou do seu responsável legal, e enviamos um link a essa pessoa. Até ela concordar, você só pode ler. Se ela disser não, ou não responder em 14 dias, excluímos a conta e os dados dela, e avisamos você. Se ela não responder e você tiver escrito algo no {{productName}}, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Sua mãe, seu pai ou seu responsável legal concorda com estes termos junto com você.

Membros que criaram conta antes de 12 de dezembro de 2026. Na próxima vez que você entrar, pedimos sua data de nascimento completa. Também pedimos que confirme seu e-mail, se ainda não confirmou. Até as duas coisas estarem feitas, você pode ler, mas não pode postar, comentar nem mandar mensagens.

Entrar com Google, Microsoft ou Discord. Esses serviços não nos dizem sua idade, então a data de nascimento e, onde for o caso, a verificação de idade continuam valendo.

Docentes. Adultos podem pedir o selo Docente confirmando um e-mail da escola ou enviando uma prova de que ensinam. Nossa equipe verifica a prova e depois a exclui. O selo permite criar espaços de turma. Ele não é uma verificação de antecedentes.

## 3. Sua conta

**Em resumo**

- Uma pessoa, uma conta. Guarde sua senha só para você.
- Avise imediatamente se outra pessoa entrar na conta.
- As contas da equipe são separadas e não podem ser usadas como contas de membro.

**Texto completo**

Sua conta é só sua. Não a compartilhe, não a venda e não deixe mais ninguém usá-la. Use um e-mail ao qual você tenha acesso, porque nós o usamos para manter sua conta segura. Se você perder esse e-mail, talvez não possamos devolver a conta.

Guarde sua senha em segurança e use uma diferente das suas outras contas. Se achar que outra pessoa entrou, mude a senha, saia de todos os dispositivos em Configurações e avise a gente. Não responsabilizamos você pelo que alguém fez depois que você nos avisou de que essa pessoa tinha entrado.

Você escolhe um nome de usuário e pode acrescentar um pseudônimo. Os dois precisam seguir as Regras da comunidade e não podem fingir ser outra pessoa, nossa equipe incluída. Os nomes de usuário terminados em _{{productName}} são da nossa equipe. Você pode mudar seu pseudônimo uma vez a cada 30 dias.

Você pode ter uma conta. Se encerramos uma conta sua por quebrar as regras, você não pode abrir outra enquanto o banimento durar, a menos que concordemos por escrito. A seção 15 diz quanto dura um banimento.

## 4. O que você escreve continua seu

**Em resumo**

- Você mantém todos os direitos sobre o que escreve.
- Você nos dá uma permissão limitada e gratuita para guardar e mostrar sua obra aos leitores que suas configurações permitem. Ela acaba quando você exclui a obra.
- Nunca vendemos nem adaptamos sua obra. Nunca a usamos para treinar IA e nunca deixamos ninguém fazer isso.

**Texto completo**

O que você escreve é seu. Você mantém os direitos autorais sobre suas histórias, poemas, peças, ensaios, comentários, posts e imagens. Você também mantém seus direitos morais de autor. Você escolhe o nome que sua obra leva, e sua obra fica íntegra.

A permissão que você nos dá. Quando você salva ou publica algo no {{productName}}, você nos dá uma licença nestes termos:

- O que ela cobre. Podemos guardar sua obra e mostrá-la aos leitores que suas configurações permitem. Podemos mostrá-la no site do {{productName}} e, quando existirem, nos aplicativos do {{productName}}. Podemos copiá-la só na medida em que o funcionamento do {{productName}} precisa. Isso quer dizer nosso banco de dados, nossos backups e caches de curta duração (cópias temporárias que ajudam as páginas a carregar mais rápido).
- As versões técnicas que isso exige. Podemos redimensionar imagens e ajustar o texto a telas diferentes. Podemos mostrar o cartão da sua história (capa, título, sinopse e pseudônimo) em prateleiras, em listas e em prévias de links. Podemos deixar os buscadores verem o que suas configurações e sua idade permitem. Podemos pôr sua obra nos arquivos de exportação que você pede.
- O que ela nunca cobre. Não podemos vender sua obra, imprimi-la nem fazer um e-book dela. Não podemos traduzi-la, adaptá-la nem modificá-la. Há uma exceção. Se sua obra for denunciada e nossa equipe de moderação não souber ler o idioma, uma máquina pode traduzi-la para a equipe, só para que ela possa decidir sobre a denúncia. Não podemos usá-la em publicidade fora do {{productName}}. Não podemos dá-la a ninguém para fins próprios. Não podemos usá-la, nem deixar ninguém usá-la, para treinar ou melhorar IA. Se um dia quisermos alguma dessas coisas, pedimos antes a você, em separado e por escrito.
- Não exclusiva, mundial e gratuita. Não exclusiva quer dizer que você pode publicar sua obra em qualquer outro lugar. Mundial quer dizer que leitores podem vê-la onde quer que o {{productName}} esteja aberto. Gratuita quer dizer que nenhum de nós paga ao outro pela licença.
- Empresas que nos ajudam. Algumas empresas hospedam e operam o {{productName}} para nós, e o Aviso de privacidade as lista. Elas só podem lidar com sua obra para fazer esse trabalho para nós.
- Quanto tempo ela dura. Ela acaba quando você exclui a obra, ou quando a obra é excluída com sua conta. Cópias podem ficar em caches por até 7 dias e em backups por até 30 dias. Guardamos uma cópia por mais tempo só em dois casos. Ou a lei exige, ou precisamos dela para uma denúncia aberta, um processo ou uma ordem de uma autoridade. Nesse caso, nós a guardamos só enquanto isso durar.
- Quem a detém: o operador indicado na página de contato. Se uma empresa assumir o {{productName}} no futuro, a licença passa para ela nos mesmos termos.

IA e coleta automática. Reservamos os direitos sobre os textos dos membros contra a mineração de textos e dados. Mineração de textos e dados quer dizer usar programas para analisar grandes quantidades de texto. Declaramos isso no formato legível por máquina que o direito da UE reconhece, para que os programas também possam ler.

O texto das histórias dos membros (os capítulos) está fechado a todos os robôs de IA que conhecemos. Ele nunca é usado para treinar IA. Toda empresa que lida com sua obra para nós está obrigada por contrato a não usá-la para treinar IA.

Buscadores e ferramentas de IA podem abrir a página de entrada de uma história e os perfis de membros adultos, para que as pessoas os encontrem. A página de entrada mostra o título, o pseudônimo de quem escreveu, a sinopse e as tags. Buscadores e ferramentas de busca com IA também podem ler o texto da maioria dos clássicos em domínio público.

Posts nos fóruns. Quando você exclui sua conta, seus posts nos fóruns ficam, para que as conversas ainda façam sentido, com o nome “Conta excluída”. A licença desses posts dura enquanto eles estiverem no ar. Exclua um post antes de sair se quiser que ele suma, ou peça que retiremos dele suas informações pessoais.

Sua cópia. Você pode baixar suas histórias como arquivos Word em Configurações a qualquer momento. Guarde uma cópia sua de tudo o que importa para você.

Proteção contra cópia. Desativamos o botão direito e a cópia no texto dos capítulos. Isso dificulta a cópia, mas não a impede: capturas de tela ainda funcionam.

## 5. O que você posta

**Em resumo**

- Poste só o que você escreveu ou pode compartilhar.
- Classifique cada história com honestidade: Para todos, Jovens adultos ou Adultos.
- Identifique fanfic, paródia e ajuda de IA.
- Uma classificação nunca torna permitido um conteúdo proibido.

**Texto completo**

Você é responsável por tudo o que publica, posta, comenta, envia ao site ou manda a alguém.

Sua própria obra. Poste só textos que você escreveu ou que tem o direito de compartilhar. Obras em domínio público podem, se você disser que são. Citações curtas podem, para resenha, crítica, comentário ou paródia, se você disser o autor e a fonte. Copiar o texto de outra pessoa e apresentá-lo como seu é plágio, e nós o removemos.

Fanfic. Você pode postar fanfic, paródia e outras obras baseadas no mundo de outra pessoa se seguir estas regras:

- o texto é seu;
- ele não é vendido;
- ele não copia trechos longos do original;
- você o identifica ao publicar.

Se um titular de direitos nos disser que uma obra de fã viola os direitos dele, seguimos a seção 7.

Pessoas reais. Você pode escrever ficção sobre figuras públicas reais se deixar claro que é ficção. Você não pode:

- escrever conteúdo sexual sobre nenhuma pessoa real;
- pôr informações privadas de pessoas reais em uma história;
- usar a ficção para assediar, ameaçar ou ridicularizar uma pessoa que não é pública.

Classificações. Classifique cada história como Para todos, Jovens adultos ou Adultos, pela parte mais forte dela. O “i” ao lado de cada classificação diz para quem ela é, e as Regras da comunidade também. Leitores mais novos que uma classificação não podem encontrar nem abrir a história, e escritores mais novos que uma classificação não podem publicar com ela. Assim, só membros com 18 anos ou mais podem ler ou publicar histórias para Adultos. Se acharmos que uma classificação é baixa demais, nós a subimos e dizemos por quê. Nunca baixamos uma classificação que você escolheu. Uma classificação nunca permite algo que as Regras da comunidade proíbem.

Escrever com IA. Ao publicar, escolha “Sem IA”, “IA para ideias ou para o esboço” ou “Escrita em parte por IA”. Às vezes vários leitores denunciam que uma IA escreveu uma história e que a pessoa não disse isso. Se nossos moderadores confirmarem, a história recebe a etiqueta “Escrita por IA, não declarada” e você recebe um alerta. Nunca usamos pontuações de detectores de IA para decidir, porque elas erram muitas vezes.

Imagens. Você pode enviar qualquer imagem que não mostre nenhuma pessoa real e que nunca mostre nudez nem sexo. Isso vale também para histórias para Adultos. Podemos verificar as imagens quando são enviadas, e uma pessoa olha cada imagem denunciada. Se uma imagem mostra alguém com menos de 18 anos de forma sexual, nós a removemos na hora e encerramos a conta. Também denunciamos o caso às autoridades onde a lei exige.

## 6. O que ninguém pode fazer no {{productName}}

**Em resumo**

- Não quebrar a lei, as Regras da comunidade nem os direitos de outras pessoas.
- Nada de robôs, coleta automática, contas falsas, leituras falsas ou formas de burlar nossos limites.
- Nada de denúncias falsas.

**Texto completo**

Com ou sem conta, você não pode:

- postar ou mandar nada ilegal, nem nada que as Regras da comunidade proíbem;
- fingir ser outra pessoa, nossa equipe incluída;
- mandar spam, correntes ou seguir contas em massa, nem fazer publicidade fora dos lugares que permitimos;
- inflar leituras, curtidas, seguidores ou níveis com robôs, contas extras ou trocas;
- copiar, coletar, rastrear ou baixar conteúdo do {{productName}} por meios automáticos (os buscadores podem rastrear o que nossas configurações permitem);
- usar conteúdo do {{productName}} para montar um conjunto de dados ou treinar IA;
- burlar nossas regras de idade, recursos de segurança, bloqueios, limites de uso ou uma suspensão;
- abrir uma conta nova enquanto durar um banimento seu;
- quebrar, sobrecarregar, sondar ou atacar o {{productName}};
- tentar chegar a dados que você não pode ver;
- fazer denúncias que você sabe que são falsas, ou denunciar a mesma coisa várias vezes para assediar alguém.

Se você fizer denúncias falsas ou repetidas, podemos deixar de tratar suas denúncias por um tempo. Dizemos por quê. Se encontrar uma falha de segurança, avise no endereço de contato.

## 7. Avisos de direitos autorais e plágio

**Em resumo**

- Se alguém postou sua obra sem permissão, avise pelo formulário de denúncia.
- Quem publicou pode responder. Decidimos com base nos fatos e avisamos vocês dois.
- Três violações de direitos autorais confirmadas encerram uma conta.

**Texto completo**

Se você acha que algo no {{productName}} viola seus direitos autorais ou outro direito, use o formulário de denúncia. Escolha “Copiado de uma obra publicada” se o texto vem de um livro ou de um artigo. Escolha “Direitos autorais” para qualquer outra cópia da sua obra, e “Outro” para qualquer outro direito. Diga:

- quem é você;
- qual obra é sua;
- onde a cópia está no {{productName}};
- por que você acha que ela viola seus direitos.

Podemos pedir provas.

Contamos a quem publicou o que foi denunciado, e essa pessoa pode responder. Se o aviso for claro e bem fundamentado, removemos ou ocultamos a cópia. Mandamos a quem publicou uma exposição de motivos, que é uma mensagem que diz o que fizemos e por quê (seção 8). Se quem publicou mostrar que o aviso estava errado, colocamos a obra de volta e avisamos vocês dois.

Cada violação de direitos autorais confirmada é uma advertência. Uma advertência dura 12 meses. Uma conta com três advertências ativas é encerrada. Um caso grave, como enviar um livro publicado inteiro, pode encerrar uma conta na hora. Uma advertência é retirada se uma contranotificação ou uma reclamação for aceita.

## 8. Como funciona a moderação

**Em resumo**

- Uma pessoa lê cada denúncia. As mais graves vêm primeiro.
- Qualquer violação pode encerrar uma conta na hora. Quebrar a lei ou as regras de segurança sempre encerra.
- Nas Regras da comunidade, em geral alertamos primeiro. Depois de três advertências, a violação seguinte encerra a conta.
- Nunca editamos suas palavras, e você sempre fica sabendo por quê.

**Texto completo**

Nossa própria equipe modera o {{productName}}, em romeno e em inglês. Não usamos empresas de moderação externas. Não analisamos seus textos automaticamente. Agimos a partir de denúncias. Se nossa equipe de moderação não souber ler o idioma de uma denúncia, uma máquina pode traduzi-la para a equipe. Quem decide é sempre uma pessoa. Qualquer pessoa pode denunciar uma história, um capítulo, um comentário, um perfil, um espaço, um tópico, um post, uma imagem ou uma mensagem, com ou sem conta. Tratamos primeiro de tudo o que possa pôr uma criança ou adolescente em risco.

O que podemos fazer. Se algo viola a lei, estes termos ou as Regras da comunidade, podemos:

- ocultar uma história, um capítulo ou um post, ou limitar quem pode ver;
- mudar as configurações dela: onde pode ser lida, se os comentários estão ativados, a classificação (só para subir) e as etiquetas;
- corrigir os detalhes dela: categoria, tags ou idioma;
- remover uma parte ilegal, ou informações pessoais de alguém. Cortamos exatamente esse trecho e deixamos visível a marca “[Removido pela equipe de moderação]”;
- ocultar uma capa (aparece no lugar uma capa automática) ou ocultar um título nas telas públicas até você mudá-lo;
- acrescentar uma nota a uma história que confirmamos ser cópia, ou removê-la;
- alertar você, limitar por um tempo o que você pode fazer, suspender sua conta ou encerrá-la.

Como escolhemos. Quebrar estes termos ou as Regras da comunidade pode fazer sua conta ser encerrada na hora, sem alerta antes. O que fazemos em geral depende do tipo de regra que você quebrou.

Encerramento na hora. Algumas regras mantêm o {{productName}} dentro da lei e seguro. Se você quebrar a lei ou uma dessas regras, encerramos a conta na hora, sem alerta. Isso inclui:

- causar dano a uma criança ou adolescente, ou aliciar menores de idade;
- conteúdo terrorista;
- ameaças reais de violência;
- compartilhar imagens íntimas de alguém;
- informar uma data de nascimento falsa;
- esconder onde você está ao criar a conta, por exemplo com uma VPN;
- burlar uma verificação de idade, o consentimento da mãe, do pai ou do responsável legal ou um banimento;
- usar a conta ou a identidade de outra pessoa;
- comprar ou vender contas.

Se antes precisarmos verificar algo, por exemplo uma tradução, suspendemos a conta até terminar de verificar.

Também podemos avisar a polícia.

Alertas primeiro. As Regras da comunidade tratam de como nos tratamos uns aos outros, de classificações e etiquetas, de spam e de jogo limpo. Se você quebrar uma delas, primeiro tentamos entender o que aconteceu. Em geral, vamos passo a passo. Cada passo é uma advertência, e uma advertência fica na conta por 12 meses:

1. Primeira advertência: um alerta, e explicamos o que mudar.
1. Segunda advertência: um alerta e um limite por 7 dias, por exemplo sem comentários nem mensagens.
1. Terceira advertência: um alerta e uma suspensão por 30 dias.
1. Depois de três advertências, a violação seguinte encerra a conta.

Uma violação grave pode pular passos.

O que nunca fazemos. Nossa equipe nunca edita suas palavras, nem se você pedir. Nunca escrevemos um título novo para você.

Você sempre tem notícias nossas. Registramos cada passo. Podemos desfazer todos os passos, menos um: quando excluímos uma imagem que mostra abuso infantil, ela some de vez. Se removemos ou limitamos algo, ou limitamos sua conta, você recebe uma exposição de motivos. Ela diz:

- o que fizemos;
- os fatos;
- se uma ferramenta automática participou;
- a regra ou a lei em que nos baseamos;
- como contestar a decisão.

Só podemos demorar a avisar você onde a lei exige, por exemplo durante uma investigação policial.

As mensagens privadas não têm criptografia de ponta a ponta, o que quer dizer que tecnicamente podemos lê-las. Precisamos disso para verificar mensagens denunciadas. A equipe só lê uma mensagem privada quando ela faz parte de uma denúncia ou a lei exige.

Espaços. Quem é responsável por um espaço e os moderadores que essa pessoa escolhe cuidam do próprio espaço, e docentes moderam seus espaços de turma. Nossos moderadores podem agir em qualquer espaço, e a decisão deles vem primeiro.

Autoridades. Cumprimos uma ordem de remoção de conteúdo terrorista em até uma hora. Se soubermos que a vida ou a segurança de alguém está em risco, podemos avisar a polícia ou os serviços de emergência.

## 9. Contestar uma decisão

**Em resumo**

- Você pode pedir que olhemos de novo em até seis meses.
- Se ainda discordar, pode ir a um organismo extrajudicial certificado ou a um tribunal.

**Texto completo**

Você pode apresentar uma reclamação contra qualquer decisão sobre seu conteúdo ou sua conta. Quem denunciou algo também pode contestar nossa decisão sobre a denúncia. Você tem seis meses. Use o link na nossa mensagem ou Configurações. Sempre que possível, quem analisa é um moderador que não tomou a primeira decisão. Dizemos o resultado e por quê. Se erramos, desfazemos o passo.

Se você está na UE, também pode levar o caso a um organismo de resolução extrajudicial de litígios certificado segundo o Regulamento dos Serviços Digitais. Participamos de boa-fé. Você pode ir a um tribunal a qualquer momento.

## 10. Como ordenamos e recomendamos

**Em resumo**

- As prateleiras usam as leituras, as curtidas, os comentários, os compartilhamentos e os capítulos terminados de todos.
- Uma prateleira, “Porque você leu”, usa as histórias que você terminou. Você pode desativá-la.
- Patrocinadores nunca podem fazer uma história subir em uma lista.

**Texto completo**

A página Ler mistura prateleiras como Populares, Novas, Concluídas e Novas vozes, para que os leitores encontrem tanto escritores novos quanto os populares. O lugar de uma história em Populares vem das leituras, das curtidas, dos comentários, dos compartilhamentos e de quantos leitores terminam os capítulos dela. A atividade recente pesa mais. Nunca usamos os votos contra, que são privados. Nossa equipe escolhe os Destaques da semana.

Só uma prateleira se baseia no que você lê. “Porque você leu” sugere histórias a partir das que você terminou. Ela começa ativada para adultos e desativada para quem tem menos de 18 anos. Você pode ativá-la ou desativá-la em Configurações › Privacidade. “Histórias parecidas” usa só totais do que muitos leitores terminaram, sem nomes. As categorias e as tags que você escolhe decidem quais prateleiras você vê primeiro, e você pode mudá-las em Configurações. Você só vê histórias classificadas para sua idade. A página “Como funciona a ordem” lista cada sinal em palavras simples.

## 11. Anúncios e patrocinadores

**Em resumo**

- Hoje não há anúncios no {{productName}}.
- Se os incluirmos, vamos identificá-los e nunca personalizá-los. Eles nunca vão aparecer dentro de uma história. Vamos atualizar estes termos antes.

**Texto completo**

Hoje não há anúncios nem itens patrocinados no {{productName}}. Se incluirmos anúncios:

- nós os identificamos com a palavra “Anúncio”;
- nós os escolhemos só pela página na tela, nunca por algo sobre você;
- nunca os mostramos dentro do texto de uma história nem em espaços de turma;
- nunca os mostramos nas páginas de cadastro, de segurança, jurídicas e de ajuda;
- atualizamos estes termos e avisamos você antes de eles começarem.

Patrocinadores nunca terão voz sobre o que publicamos, ordenamos ou removemos.

## 12. Planos e Pro grátis

**Em resumo**

- O {{productName}} é grátis. O Pro é grátis por um tempo para os primeiros membros.
- O Pro grátis nunca vira um plano pago sozinho.
- Ainda não aceitamos pagamentos.

**Texto completo**

Por quanto tempo você tem o Pro grátis depende de como criou a conta:

- se criou a conta por um link de convite, 24 meses a partir do dia em que a criou;
- se criar a conta até 31 de janeiro de 2027 (horário da Romênia), 12 meses;
- se as duas coisas valerem, o período mais longo.

O Pro grátis não custa nada, e nunca pedimos seu cartão. Ele nunca vira um plano pago sozinho. Quando acaba, sua conta volta ao plano grátis, a menos que você mesmo escolha um plano pago. Mostramos no {{productName}} o que o Pro inclui. Avisamos você pelo menos 30 dias antes de o seu Pro grátis acabar.

Hoje não aceitamos pagamentos. Até aceitarmos, cada membro tem todos os recursos Premium de graça. Premium quer dizer o que o {{productName}} descreve como Premium no momento. Antes de aceitarmos pagamentos, vamos acrescentar os termos dos planos pagos e avisar você primeiro. Eles vão incluir seu direito de cancelar em até 14 dias, onde a lei o dá.

## 13. Outros serviços e links

Links em histórias e posts levam a sites que não controlamos.

## 14. Quando estes termos mudam

**Em resumo**

- Avisamos uma mudança importante com pelo menos 30 dias de antecedência, e você a aceita antes de postar de novo.
- Uma mudança nunca vale para o passado.

**Texto completo**

Só mudamos estes termos por um bom motivo:

- uma mudança na lei, ou uma ordem de uma autoridade;
- um recurso novo ou retirado;
- uma mudança em como mantemos o {{productName}}, por exemplo se uma empresa o assumir;
- mau uso ou um risco de segurança que precisamos tratar;
- para deixar os termos mais claros.

Em uma mudança importante, dizemos a você no {{productName}} e por e-mail o que mudou e por quê. Avisamos com pelo menos 30 dias de antecedência, a menos que a lei ou um risco de segurança exija que seja antes. Você pode continuar lendo, mas aceita a nova versão antes de postar de novo. Se não quiser aceitá-la, pode baixar seus dados e excluir sua conta.

Uma mudança nunca vale para coisas que aconteceram antes dela. A correção de um erro de digitação ou uma redação mais clara que não muda o sentido vale a partir do momento em que a publicamos.

Você pode ler estes termos em todos os idiomas que o {{productName}} oferece. Todas as versões são igualmente válidas. Se um dia forem diferentes, vale a que for mais favorável a você. Se uma versão curta e o texto completo parecerem se contradizer, vale o texto completo, e corrigimos a versão curta.

## 15. Saída, suspensão e encerramento

**Em resumo**

- Você pode excluir sua conta a qualquer momento, com 14 dias para mudar de ideia.
- Podemos suspender ou encerrar uma conta que quebra as regras (seção 8), e dizemos por quê.
- Contas sem uso são encerradas depois de 5 anos.

**Texto completo**

Sair. Você pode excluir sua conta a qualquer momento em Configurações. Nós a desativamos na hora e a excluímos de vez depois de 14 dias. Você pode mudar de ideia antes disso. Os backups que ainda a contêm são substituídos em até 30 dias depois disso. Excluímos suas histórias, seus capítulos e seus comentários junto com a conta. Seus posts nos fóruns ficam com o nome “Conta excluída”. Se quiser seus dados e suas histórias, baixe-os antes.

Suspensão. Enquanto sua conta está suspensa, você ainda pode entrar, ler, contestar a decisão e baixar seus dados. Você não pode postar, comentar nem mandar mensagens. Dizemos quanto tempo dura.

Encerramento. Se encerramos sua conta por quebrar as regras, ela continua encerrada. Você não pode abrir outra enquanto o banimento durar. Bloqueamos o e-mail que você usou. Podemos encerrar qualquer conta nova que, com bons motivos, acreditamos ser sua. Antes de encerrar uma conta, avisamos você e damos a chance de responder. Não fazemos isso quando o dano é grave ou a lei nos impede.

Quanto dura um banimento. Um banimento dura 3 anos. Os 3 anos começam no dia em que encerramos a conta. Se você apresentar uma reclamação, eles começam no dia em que a decidimos. Se encerramos a conta por causa de uma imagem sexual de uma criança ou adolescente, você nunca mais pode abrir outra. Se a encerramos só porque você não enviou a prova de idade, o banimento dura 12 meses. Se você tinha menos de 18 anos quando banimos você, pode pedir que o banimento acabe antes. Uma pessoa decide e diz a você por quê.

Uma cópia dos seus dados. Quando encerramos sua conta, mandamos por e-mail um link para uma cópia dos seus dados, com suas histórias dentro. Você não precisa pedir. Do que você criou, deixamos de fora só o que é ilegal compartilhar. Dizemos o que deixamos de fora e por quê. A cópia também não inclui dados sobre outras pessoas, nossas notas internas nem alguns dados de segurança e proteção. Eles ficam fora de todo download de dados. Se a lei ou um caso policial nos obriga a esperar, mandamos a cópia mais tarde. Se você nunca confirmou seu e-mail, escreva para nós desse endereço e mandamos o link. O link funciona por até 7 dias. Se ele não funcionar mais, peça um novo.

O que excluímos. Excluímos as histórias e tudo o mais que há na conta encerrada 12 meses depois do início do banimento. Mandamos um e-mail 30 dias antes. Excluímos antes, 30 dias depois de encerrar a conta, em dois casos. Ou temos bons motivos para achar que você ainda não tem a idade mínima para criar conta no seu país, ou a mãe, o pai ou o responsável legal precisa concordar e não concordou. Mandamos a cópia antes. Você pode pedir que excluamos mais cedo. Nesse caso, mandamos primeiro a cópia e excluímos em até um mês depois do seu pedido. Enquanto uma reclamação, um caso ou uma ordem de uma autoridade estiver em aberto, esperamos com os itens de que ele trata. Depois de excluir algo, não podemos trazê-lo de volta, nem se sua reclamação for aceita. O Aviso de privacidade diz o que guardamos.

Contas que ninguém usa. Se ninguém entrar em uma conta por 5 anos, nós a encerramos e a excluímos. Mandamos antes os e-mails descritos no Aviso de privacidade. Depois guardamos as histórias, os capítulos e o Story Atlas dela (não as imagens) em um arquivo privado por mais 5 anos. Ninguém lê o arquivo. Para ter as histórias de volta, abra uma conta nova com o mesmo e-mail e prove que a antiga era sua. Se você mesmo excluir sua conta, não arquivamos nada.

Se fecharmos o {{productName}}, avisamos você pelo menos 60 dias antes, para que possa baixar seus dados e suas histórias.

Se um membro morrer. Um familiar ou a pessoa que cuida da herança pode escrever para nós. Encerramos a conta e, onde a lei permite, dizemos como as histórias podem ser preservadas.

O que fica depois do fim. As seções 4 (para os posts nos fóruns que continuam no ar), 7, 9, 16 e 17 continuam valendo depois que o contrato acaba.

## 16. Nossa responsabilidade

**Em resumo**

- Trabalhamos para manter o {{productName}} seguro e no ar, mas às vezes ele pode falhar.
- Somos responsáveis pelos danos que causamos, como a lei diz. Seus direitos de consumidor continuam.
- Alguns clássicos são documentos históricos com os quais não concordamos. Você os abre por escolha própria e responde pelo que faz com eles.

**Texto completo**

Trabalhamos para manter o {{productName}} seguro, privado e no ar e para cumprir estes termos. Não podemos prometer que ele estará sempre disponível ou sem erros. Podemos mudar ou retirar recursos. Se retirarmos um de que você depende, avisamos com boa antecedência.

A lei dá aos consumidores uma garantia legal para serviços digitais, e você a mantém. Se o {{productName}} não funcionar como estes termos descrevem, nós o consertamos. Você também tem as soluções que a lei prevê.

Somos responsáveis pelos danos previsíveis que causamos ao violar estes termos ou a lei. Nada nestes termos limita:

- nossa responsabilidade por morte ou lesão corporal;
- nossa responsabilidade por danos causados de propósito ou por negligência grave;
- qualquer direito seu de consumidor que a lei não nos deixa limitar.

Não somos responsáveis pelo que outras pessoas postam. Mas agimos a partir de denúncias, como estes termos explicam.

Documentos históricos na biblioteca. Alguns clássicos da biblioteca são documentos históricos que expressam ideias que rejeitamos. Um exemplo são textos políticos extremistas de extrema direita ou de extrema esquerda. Nós os hospedamos só para que as pessoas possam estudar e entender a história. Hospedá-los não quer dizer que concordamos com eles ou que os recomendamos.

- Classificação Adultos: essas obras são classificadas como Adultos.
- Confirmação obrigatória: você precisa confirmar um aviso antes de lê-las.
- Limites legais: elas ficam ocultas nos países em que a lei as proíbe.
- Sua responsabilidade: lê-las é uma escolha sua, e você é responsável pelo que faz com o que lê. Na medida em que a lei permite, não somos responsáveis pelas opiniões, escolhas ou ações de nenhum leitor. Mantemos toda a responsabilidade que a lei não nos deixa limitar (veja acima).

## 17. Reclamações, a lei e os tribunais

**Em resumo**

- Fale primeiro com a gente. Respondemos em romeno ou em inglês.
- Vale a lei sueca, mas você mantém a proteção ao consumidor do país em que mora e pode ir a um tribunal lá.

**Texto completo**

Se algo der errado, fale primeiro com a gente pelo Fale conosco ou no endereço de contato. Para decisões sobre conteúdo ou contas, use os caminhos da seção 9.

Se não ficou satisfeito com a forma como tratamos uma reclamação, você pode ir a:

- Allmänna reklamationsnämnden (ARN, o órgão sueco para litígios de consumo), ou o órgão de defesa do consumidor onde você mora;
- Konsumentverket (a autoridade sueca do consumidor), ou a autoridade do consumidor onde você mora, por exemplo a ANPC na Romênia;
- PTS (chamada Digitaliseringsmyndigheten a partir de 1º de janeiro de 2027), a autoridade sueca que supervisiona as plataformas online, ou o Coordenador dos Serviços Digitais do seu próprio país da UE, por exemplo a ANCOM na Romênia.

A lei sueca rege estes termos. Onde quer que você more, na UE ou fora dela, você mantém a proteção das leis obrigatórias de defesa do consumidor do seu país. Você pode ir a um tribunal lá. Nunca pedimos que consumidores abram mão do direito de ir a um tribunal ou de participar de uma ação coletiva.

Se um tribunal considerar inválida uma parte destes termos, o resto continua valendo. Se não aplicarmos um termo na hora, ainda podemos aplicá-lo mais tarde.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'pt', $legal_text$Aviso de privacidade$legal_text$,
  $legal_text$## Em resumo

- Coletamos o mínimo que podemos: seu e-mail, seu nome de usuário, sua data de nascimento e o que você escolhe postar.
- Usamos esses dados para manter sua conta, proteger as pessoas e cumprir a lei. Nunca os usamos para escolher anúncios, e não rastreamos você.
- Abaixo da idade de consentimento digital do seu país (16 anos na Romênia), sua mãe, seu pai ou seu responsável legal também precisa concordar.
- Algumas empresas nos ajudam, a maioria na UE. Cada uma é citada aqui pelo nome.
- Você pode ver, baixar, corrigir e excluir seus dados. Também pode reclamar à IMY, a autoridade sueca de proteção de dados, ou à autoridade do lugar onde mora.

## 1. Quem cuida dos seus dados

**Em resumo**

- {{operatorName}}, o fundador que mantém o {{productName}}, é responsável pelos seus dados.
- Perguntas sobre seus dados: {{privacyEmail}}.

**Texto completo**

O {{productName}} é mantido pelo seu fundador, {{operatorName}}, como pessoa física. Se uma empresa o assumir no futuro, avisaremos você antes que isso aconteça. Nosso endereço postal está na página de contato. Somos o “responsável pelo tratamento” dos seus dados pessoais. Isso quer dizer que decidimos como e por que eles são usados, e que respondemos pelo cuidado com eles.

Como falar com a gente sobre seus dados: {{privacyEmail}}, ou Fale conosco em Configurações. Você pode escrever em romeno ou em inglês.

Com o nosso tamanho, não somos obrigados a nomear um encarregado da proteção de dados. As perguntas sobre seus dados vão para {{privacyEmail}}.

Espaços de turma. Em um espaço de turma, a escola é responsável pelas informações que o docente fornece, como materiais de aula, notas e comentários de avaliação. As obras são dos estudantes, e nós somos responsáveis por tudo o mais no {{productName}}.

Este aviso pode mudar. Se fizermos uma mudança importante, avisamos você no {{productName}} antes que ela passe a valer. Guardamos cada versão anterior com a data dela. Se quiser ler uma, peça a nós.

## 2. O que coletamos

**Em resumo**

- Seu e-mail, sua senha, sua data de nascimento, seu nome de usuário e seu pseudônimo, se você acrescentar um. Guardamos sua senha em uma forma que ninguém consegue ler.
- O que você escreve, comenta e manda em mensagens, e as imagens que envia.
- No Reino Unido, na Austrália e no Brasil, o resultado da sua verificação de idade com a Didit: passou ou não. Nunca a foto.
- Seu país, que tiramos da sua conexão quando você cria a conta. Se você criou a conta até 12 de dezembro de 2026, talvez tenha escolhido o país por conta própria, com sua província ou seu estado. A seção 3 diz para que o usamos.
- Só no Canadá e nos Estados Unidos: sua província ou seu estado, se tiver regras de idade próprias. Nós o tiramos da sua conexão quando você cria a conta.

**Texto completo**

Coletamos o mínimo que podemos. Aqui está tudo.

O que você nos dá:

- Sua conta: seu e-mail, sua senha e sua data de nascimento. Guardamos a senha em uma forma ilegível, que ninguém consegue ler, nem nós. Nunca pedimos seu nome legal.
- O Pro, se você o tem de graça: por que o recebeu e a data em que acaba. O motivo é um link de convite ou ter criado a conta até 31 de janeiro de 2027. Ninguém mais no {{productName}} vê isso.
- Seu perfil: seu nome de usuário e, se você os acrescentar, seu pseudônimo e sua bio. Guardamos o avatar desenhado que você monta como uma lista das escolhas que fez. Ele nunca é uma foto, e nada é enviado.
- Suas configurações: o idioma da interface e a aparência do site para você (tema, modo claro ou noturno, temas sazonais ativados ou não). Também guardamos as categorias e as tags de que você gosta, e seu condado ou sua região, se escolher um.
- O mês do seu aniversário, se você o acrescentar: só o mês, nunca o dia nem o ano. Só você o vê, e só o usamos para desejar a você um feliz mês de aniversário. Você pode retirá-lo em Configurações a qualquer momento.
- O que você cria: histórias, capítulos, rascunhos, comentários, posts nos fóruns, mensagens privadas, imagens e desenhos. Também as classificações e as etiquetas que dá às suas histórias.
- O que você faz: curtidas, quem e o que você segue, sua biblioteca e onde você está em uma história, e votos contra, que são privados (só nossa equipe pode vê-los). As leituras são contadas por dia como totais, não como uma lista de quem leu o quê. Há uma exceção. Em uma turma que usa pontos, anotamos quais capítulos de colegas você abriu, porque você só pode dar pontos a um capítulo que abriu. Seu docente e seus colegas não podem ver essa anotação.
- Seus dias de escrita: quantas palavras você adiciona aos seus capítulos a cada dia. Guardamos só o número, nunca as palavras. Nenhum outro membro pode vê-lo.
- Quando você fala com a gente: mensagens de ajuda, denúncias que você faz, reclamações contra decisões e pedidos de dados.
- O selo Docente, se você o pedir: seu e-mail da escola ou a prova que você envia. Excluímos a prova depois de verificá-la.
- Prova de idade, só se nós a pedirmos: um documento como passaporte, carteira de identidade ou certidão de nascimento. Uma pessoa da nossa equipe o usa para verificar sua idade e para mais nada. Nós o excluímos assim que decidimos, em no máximo 30 dias. Se você não tem documento, sua mãe, seu pai ou seu responsável legal pode ajudar. Temos então o e-mail dessa pessoa, a identidade dela e sua certidão de nascimento.

O que recebemos de outros:

- Da Didit: o resultado da sua verificação de idade, que é “13 anos ou mais”, “18 anos ou mais” ou não aprovada. Também recebemos a data e como a verificação foi feita (estimativa por selfie ou verificação por uma pessoa). A Didit nunca nos manda a foto. Nosso servidor lê a idade estimada uma vez, para compará-la com sua data de nascimento, e nunca a guarda.
- Da sua mãe, do seu pai ou do seu responsável legal, se você está abaixo da idade de consentimento digital do seu país: o e-mail e a resposta dessa pessoa. Também guardamos a data e a versão deste aviso que ela viu.
- Do Google, da Microsoft ou do Discord, se você entra com eles: seu e-mail. Se você permitir, também recebemos seu nome (do Discord, seu nome de usuário). Eles não nos dizem sua idade.
- Seu país: quando você cria a conta, nós o lemos da sua conexão de internet e guardamos só o código do país. No Canadá e nos Estados Unidos também lemos sua província ou seu estado. Só guardamos o código dele se esse lugar tiver regras de idade próprias.
- Seu fuso horário, como Europe/Stockholm: nós o lemos do seu dispositivo quando você usa o {{productName}}. Guardamos só o mais recente. Nenhum outro membro pode vê-lo, e nossas páginas da equipe não o mostram.
- Seu endereço IP (o número que identifica sua conexão de internet): quando você cria uma conta, guardamos o endereço em uma forma ilegível, por 30 dias, por segurança. A Supabase, que opera nosso sistema de entrada, também guarda o endereço completo de cada entrada até você sair nesse dispositivo. Não usamos o endereço completo e não o mostramos a ninguém, com uma exceção. Se nossa equipe confirmar uma suspeita de imagem sexual de uma criança ou adolescente, guardamos os endereços IP que temos dessa conta, para a polícia. Se uma conta banida usou o mesmo endereço ilegível nos últimos 30 dias, um moderador olha a conta nova. Não bloqueamos ninguém por isso, já que escolas e famílias dividem conexões.
- Como o aplicativo funciona para você: guardamos um registro cada vez que o aplicativo pede algo aos nossos servidores. Ele diz que tipo de pedido foi, se deu certo, o código do erro e quanto demorou. Também diz em que página você estava, a versão do aplicativo e, se você tinha entrado, o ID da sua conta. Nunca diz o que você mandou nem o que viu. Só o dono e os administradores podem olhar, e registramos cada consulta aos pedidos de uma pessoa. Excluímos os registros depois de 30 dias.
- De outras pessoas: denúncias sobre você ou seu conteúdo e, em um espaço de turma, o que seu docente acrescenta.
- De autoridades: ordens e pedidos que elas nos mandam.
- Da nossa equipe: notas curtas que ela deixa na sua conta para os colegas. São exemplos o que você perguntou à ajuda ou o que um moderador verificou. As notas contêm fatos e nunca são públicas. Você pode pedir para vê-las.

Seu ID de usuário. Cada conta recebe um ID aleatório e permanente que liga tudo o que você cria no {{productName}}. Nenhum outro membro o vê. Nossa equipe pode vê-lo, para encontrar a conta certa. Você o encontra nos seus próprios downloads de dados.

O que nunca coletamos:

- seu nome legal;
- sua localização exata;
- seus contatos;
- nenhuma selfie.

Os certificados mostram seu pseudônimo ou seu nome de usuário. Um docente pode imprimir certificados da turma com nomes reais. O docente digita esses nomes ao imprimir, e nós não os guardamos.

Os únicos documentos de identidade que chegamos a ter são provas de idade, enviadas a nós para verificação por uma pessoa. Nós os excluímos assim que decidimos (veja “Prova de idade” abaixo).

O que você precisa nos dar. Para criar uma conta, precisamos do seu e-mail, de uma senha ou de um link de entrada e da sua data de nascimento. Se você está abaixo da idade de consentimento digital do seu país, também precisamos da concordância da sua mãe, do seu pai ou do seu responsável legal. Sem isso, não podemos abrir uma conta para você. Todo o resto fica a seu critério.

Verificação de idade no Reino Unido, na Austrália e no Brasil. Se você cria a conta em um desses países, também precisa de uma verificação de idade com a Didit.

## 3. Por que os usamos

**Em resumo**

- Para manter sua conta e mostrar sua obra aos leitores.
- Para proteger as pessoas, com verificações de idade, consentimento da mãe, do pai ou do responsável legal e moderação, que pode incluir a verificação de imagens.
- Usamos seus dados para dar a você o serviço que pediu ao criar a conta, porque a lei exige ou para manter o {{productName}} seguro. Alguns extras opcionais precisam do seu consentimento. Cada uso e o motivo dele estão listados abaixo.

**Texto completo**

A lei diz que precisamos de um motivo válido, chamado “base legal”, para cada forma como usamos seus dados. Estes são os motivos que usamos:

- Contrato: precisamos dos dados para dar a você o que pediu ao criar a conta.
- Obrigação legal: uma lei nos manda usar os dados.
- Consentimento: você, sua mãe, seu pai ou seu responsável legal disse sim.
- Interesse legítimo: temos um bom motivo para usar os dados, e seus direitos não pesam mais do que ele. Você pode se opor.
- Interesses vitais: precisamos proteger a vida ou a segurança de alguém.

Aqui está cada uso e o motivo dele.

Manter sua conta e mostrar sua obra. Isso inclui:

- criar sua conta, e dar a você o Pro grátis, se for o caso;
- mostrar suas histórias, seus comentários e seus posts aos leitores que suas configurações permitem;
- mensagens, notificações, sua biblioteca e suas configurações.

Base legal: o contrato entre nós. Essas são as coisas que você pediu quando aceitou os Termos (RGPD, art. 6(1)(b)). Se você está abaixo da idade de consentimento digital do seu país, sua mãe, seu pai ou seu responsável legal também precisa concordar.

Sua data de nascimento. Nós a usamos para aplicar as regras de idade no dia certo. Essas regras decidem quais histórias você pode ver e quando valem as proteções para menores de 18 anos. Onde seu país exige, elas também decidem se a mãe, o pai ou o responsável legal precisa concordar. Pedimos a data inteira porque só o ano não nos diz o dia exato em que você faz 13, 16 ou 18 anos.

Base legal: o contrato com você (RGPD, art. 6(1)(b)) e nossas obrigações legais de proteger menores (RGPD, art. 6(1)(c); Regulamento dos Serviços Digitais, art. 28).

Verificar sua idade. A lei exige uma verificação de idade de verdade no Reino Unido, na Austrália e no Brasil. Se você cria a conta em um desses países, a Didit verifica sua idade. Guardamos o resultado, como foi feita e quando. Nos outros países não há selfie. Usamos a data de nascimento que você informa. Se temos bons motivos para achar que ela é falsa, pedimos uma prova de idade (Termos, seção 2).

Base legal: nossa obrigação legal nesses países. Para a estimativa por selfie, é seu consentimento explícito na tela da Didit (RGPD, art. 9(2)(a)).

Prova de idade. Às vezes precisamos verificar sua idade manualmente. Por exemplo, uma verificação de idade pode não bater com a data de nascimento que você informou. Ou podemos ter bons motivos para achar que uma data de nascimento é falsa. Abrimos então um pedido de ajuda e pedimos uma prova de idade. Até decidirmos, você só pode ler.

Também pedimos uma prova de idade se você nos disser que sua data de nascimento está errada, a data na sua conta disser que você tem menos de 18 anos e a data certa mostrar que você é mais velho. Enquanto verificamos isso, você pode usar sua conta como antes.

Você pode enviar um passaporte, uma carteira de identidade ou uma certidão de nascimento. Serve qualquer documento oficial que mostre sua data de nascimento, porque nem todo mundo da sua idade tem carteira de identidade. Envie o documento inteiro, sem partes cobertas ou cortadas, para que possamos ver que é verdadeiro.

Se você não tem documento, sua mãe, seu pai ou seu responsável legal pode ajudar. Você nos dá o e-mail dessa pessoa, e mandamos a ela um link privado. Ela envia a própria identidade e sua certidão de nascimento. Usamos os dois só para confirmar sua idade e que ela é sua mãe, seu pai ou seu responsável legal. As regras de exclusão abaixo também valem para os arquivos dela.

Uma pessoa da nossa equipe verifica o documento. Olhamos só sua data de nascimento e se o documento é verdadeiro. Não copiamos mais nada dele, e o usamos só para confirmar sua idade. Excluímos o arquivo assim que decidimos, em no máximo 30 dias. Guardamos só o resultado, a data e quem decidiu.

Se corrigimos sua data de nascimento, salvamos a nova data na sua conta. O registro da nossa equipe guarda a data antiga e a nova por 3 anos.

Base legal: nossa obrigação legal de proteger menores (RGPD, art. 6(1)(c); Regulamento dos Serviços Digitais, art. 28) e o contrato com você (RGPD, art. 6(1)(b)).

Membros que criaram conta antes de 12 de dezembro de 2026. Na próxima vez que você entrar, pedimos sua data de nascimento completa. Também pedimos que confirme seu e-mail, se ainda não confirmou. Guardamos o ano e o mês ao lado da data completa, porque algumas das nossas regras de idade leem só esses dois.

Consentimento da mãe, do pai ou do responsável legal abaixo da idade de consentimento digital do seu país. Pedi-lo, registrá-lo e comparar com ele o pedido de uma mãe, de um pai ou de um responsável legal. Base legal: a lei exige que nós o obtenhamos e possamos mostrar que o obtivemos.

Sugerir escritores a outros leitores. Mostramos seu nome de usuário ou pseudônimo, seu avatar e suas histórias publicadas em listas como Novas vozes e Escritores para seguir. Só fazemos isso enquanto “Sugerir a mim e minhas histórias a outras pessoas” estiver ativado em Configurações › Privacidade. Começa ativado para adultos e desativado para quem tem menos de 18 anos.

Se você está abaixo da idade de consentimento digital do seu país, sua mãe, seu pai ou seu responsável legal também precisa dizer sim. Isso é separado do consentimento para a conta, e essa pessoa pode retirá-lo a qualquer momento.

Base legal: para adultos, nosso interesse legítimo em ajudar leitores a encontrar escritores. Você pode desativar a qualquer momento. Para membros com menos de 18 anos, seu consentimento, porque é você quem ativa. Abaixo da idade de consentimento digital do seu país, também o consentimento da sua mãe, do seu pai ou do seu responsável legal.

Proteger as pessoas. Lemos denúncias, moderamos, alertamos, suspendemos, mandamos exposições de motivos e tratamos reclamações contra decisões. Também verificamos as imagens quando são enviadas, enquanto essa verificação estiver ativada. Base legal: nossas obrigações legais segundo o direito da UE sobre plataformas. É também nosso interesse legítimo em manter o {{productName}} seguro, sobretudo para os jovens.

Proteger alguém em perigo. Se a vida ou a segurança de alguém está em risco, podemos compartilhar o necessário com a polícia ou os serviços de emergência. Base legal: nossa obrigação legal de comunicar ameaças à vida ou à segurança, e a proteção dos interesses vitais de alguém.

Endereços IP para a polícia. Se nossa equipe confirmar uma suspeita de imagem sexual de uma criança ou adolescente, guardamos os endereços IP que temos dessa conta, para que a polícia possa descobrir quem os usou. Base legal: nosso interesse legítimo em proteger crianças ou adolescentes.

Contas encerradas por um banimento. Ocultamos a conta e tudo o que há nela de todos, menos da nossa equipe. Nós a guardamos como prova por 12 meses, para podermos responder a uma reclamação. Também guardamos uma forma ilegível do e-mail, para que ele não possa ser usado para criar conta de novo enquanto o banimento durar.

Quando encerramos sua conta, mandamos por e-mail um link para uma cópia dos seus dados, com suas histórias dentro. Você não precisa pedir. Do que você criou, deixamos de fora só o que é ilegal compartilhar. Dizemos o que deixamos de fora e por quê. A cópia também não inclui dados sobre outras pessoas, nossas notas internas nem alguns dados de segurança e proteção. Eles ficam fora de todo download de dados. Se a lei ou um caso policial nos obriga a esperar, mandamos a cópia mais tarde. Se você nunca confirmou seu e-mail, escreva para nós desse endereço e mandamos o link. O link funciona por até 7 dias. Se ele não funcionar mais, peça um novo. Base legal da cópia: nosso contrato com você, os Termos.

Excluímos suas histórias, seus comentários, seus posts nos fóruns, suas mensagens e seu perfil 12 meses depois do início do banimento. Mandamos um e-mail 30 dias antes. A seção 5 cita dois casos em que os excluímos depois de 30 dias. Se você pedir que os excluamos mais cedo, mandamos primeiro a cópia e os excluímos em até um mês depois do seu pedido. Depois de excluí-los, não podemos trazê-los de volta, nem se sua reclamação for aceita. Guardamos por mais tempo o banimento, o caso sobre ele e o e-mail ilegível. Também guardamos os registros que a seção 5 lista com um prazo próprio. Se a lei nos obriga a guardar algo por mais tempo, guardamos só isso.

Se retiramos o banimento, excluímos o endereço ilegível, e você pode excluir a conta. Você pode se opor ao que guardamos. Uma pessoa então analisa seus motivos e responde a você. Base legal do que guardamos: nosso interesse legítimo em manter fora quem foi banido e em mostrar por que encerramos a conta.

Ordens de autoridades. Cumprir ordens de remoção e outras ordens, e guardar o conteúdo removido como a lei exige. Base legal: obrigação legal.

Segurança e combate ao spam. Endereços IP ilegíveis, o endereço IP de cada entrada, limites de entrada e limites contra spam. Base legal: nosso interesse legítimo em manter seguras as contas e o {{productName}}.

Manter o aplicativo funcionando. O registro dos pedidos do aplicativo (acima), para encontrar e corrigir falhas e para rastrear um problema que você nos conta. Base legal: nosso interesse legítimo em um aplicativo que funciona.

Seu país. Não perguntamos qual é. Nós o lemos da sua conexão quando você cria a conta, e nunca lemos sua localização exata. Ele define as idades que valem para você: a idade para criar conta e a idade abaixo da qual a mãe, o pai ou o responsável legal precisa concordar. Também o usamos para ocultar histórias que não estão disponíveis onde você está. E contamos leituras, curtidas, comentários e membros por país, como totais.

Base legal: nossa obrigação legal de aplicar as regras de idade do lugar onde você mora. Para os outros usos, é nosso interesse legítimo em respeitar os direitos autorais e em mostrar o que é popular em cada país.

Sua província ou seu estado, só no Canadá e nos Estados Unidos. Algumas províncias e alguns estados têm regras de idade próprias (veja “Idades por país”). Quando você cria a conta lá, lemos sua província ou seu estado da sua conexão, para que valham as idades certas. Nunca lemos sua localização exata. Só guardamos essa informação se o lugar tiver regras de idade próprias, e não a usamos para mais nada.

Às vezes não conseguimos saber em que província ou estado você está. Valem então as idades mais rigorosas desse país:

- no Canadá, a mãe, o pai ou o responsável legal precisa concordar se você tem menos de 14 anos;
- nos Estados Unidos, você não pode criar conta se tem menos de 14 anos. A mãe, o pai ou o responsável legal precisa concordar se você tem menos de 18 anos.

Se erramos, escreva para nós e corrigimos. Base legal: nosso interesse legítimo em seguir as leis de idade do lugar onde você mora e em proteger menores.

Responder a você. Respondemos a pedidos de ajuda e a pedidos de dados. Base legal para a ajuda: o contrato entre nós (RGPD, art. 6(1)(b)). Base legal para os pedidos de dados: nossa obrigação legal de responder a pedidos sobre seus dados.

Selos Docente e certificados. Verificar que você ensina, e imprimir certificados com seu pseudônimo ou seu nome de usuário. Base legal: seu consentimento para o selo Docente; o contrato com você para os certificados (RGPD, art. 6(1)(b)).

Manter os posts nos fóruns depois que uma conta é excluída. Para que as conversas ainda façam sentido, os posts ficam com o nome “Conta excluída”. Base legal: nosso interesse legítimo em manter as discussões legíveis. Você pode pedir que removamos informações pessoais que estejam neles.

Guardar registros para o caso de um litígio. Guardar denúncias e decisões por um tempo limitado depois que são fechadas. Base legal: nosso interesse legítimo em poder mostrar o que aconteceu se uma decisão for contestada.

Contar o que funciona. Contamos estas coisas como totais, sem cookies e sem rastrear ninguém:

- obras, capítulos e comentários publicados;
- leituras e capítulos terminados;
- contas criadas, membros ativos e leitores que voltam;
- pessoas que adicionam palavras aos seus capítulos, e quantas palavras elas adicionam juntas;
- minutos passados no aplicativo e lendo.

Para contar os membros ativos, guardamos uma data por membro: o último dia em que você usou o aplicativo. Cada novo dia substitui o anterior, então essa data nunca vira uma lista de dias ou de páginas. Excluímos a data 35 dias depois da sua última visita.

Para contar quem escreve e as palavras, usamos os dias de escrita de todos os membros. Guardamos só os totais, e os totais nunca mostram quem escreveu. Podemos mostrar os totais de um mês em nossas páginas, mas só quando pelo menos cinco membros escreveram naquele mês.

Também contamos quantos membros cada país tem. Podemos mostrar esse total nas nossas páginas, só para países com cinco membros ou mais. O total inclui membros de todas as idades e nunca mostra o nome nem a idade de ninguém.

Base legal: nosso interesse legítimo em saber como vai o {{productName}} e em mostrar isso.

Excluir contas que ninguém usa. Para isso guardamos uma segunda data, separada da anterior: o último dia em que você entrou ou usou o aplicativo. Cada novo dia substitui o anterior. Guardamos essa data enquanto você tiver uma conta. Enquanto ninguém usa uma conta, acontece o seguinte:

- mandamos um lembrete por e-mail uma vez por ano, e a cada 3 meses no quinto ano;
- depois de 5 anos, avisamos por e-mail que a conta será encerrada em 30 dias;
- no dia em que ela é encerrada, mandamos por e-mail um link para baixar uma cópia dos seus dados. O link funciona por 14 dias a partir desse dia, e você precisa entrar na conta para usá-lo;
- depois excluímos a conta e tudo o que há nela, da mesma forma que quando você mesmo a exclui.

Para manter a conta, entre e use o site a qualquer momento antes disso. Só baixar a cópia não mantém a conta. Base legal: guardamos dados pessoais só enquanto são necessários (RGPD, art. 5(1)(e)).

O arquivo de histórias. Quando excluímos uma conta sem uso, guardamos as histórias, os capítulos e o Story Atlas dela (não as imagens) em um arquivo privado por mais 5 anos. Fazemos isso para que quem escreveu possa tê-los de volta. Ninguém lê o arquivo, nem nossa equipe. Nada é arquivado quando você mesmo exclui sua conta.

Com as histórias guardamos o que nos permite reconhecer quem as escreveu: o ano de nascimento, o pseudônimo e o nome de usuário. Também guardamos uma forma ilegível do e-mail (um hash), nunca o endereço em si.

Para ter as histórias de volta, abra uma conta nova com o mesmo e-mail e confirme-o. Depois informe o ano de nascimento e mais o pseudônimo, o nome de usuário ou o título de uma história. Três tentativas erradas bloqueiam o formulário por um dia.

Excluímos o arquivo depois de 5 anos. Nós o excluímos antes se as histórias forem recuperadas, se você nos pedir ou se o {{productName}} fechar. Base legal do arquivo: nosso interesse legítimo, e o de quem escreveu, em não perder a obra (RGPD, art. 6(1)(f)). Você pode se opor a qualquer momento.

Sugestões a partir da leitura. Quando você termina uma história, isso pode contar para “Histórias parecidas”. Essa lista mostra histórias que pelo menos 5 dos mesmos leitores terminaram. Ela usa totais sem nomes. A página Ler também mostra “Porque você leu”, a partir das histórias que você terminou. Está ativado para adultos e desativado para quem tem menos de 18 anos. Você pode ativar ou desativar em Configurações › Privacidade. Base legal: nosso interesse legítimo. Para membros com menos de 18 anos, ativar é uma escolha deles.

Seu fuso horário e seus dias de leitura. Usamos seu fuso horário para as horas de silêncio, os lembretes, os horários nos seus e-mails e seu gráfico de leitura. Não o usamos para mais nada. Se não o conhecemos, usamos o fuso horário principal do seu país. Se você nos pedir para contar seus dias de leitura, com ou sem sequência, também guardamos os minutos que você lê por dia, sua meta diária e o horário do seu lembrete. Nenhum outro membro pode vê-los. Base legal: o contrato com você. Para as horas de silêncio que protegem membros com menos de 18 anos, é nosso interesse legítimo em deixá-los descansar à noite.

Seus dias de escrita. Mostramos a você os dias em que você escreveu e até onde chegou no seu mês de escrita. Base legal: o contrato com você.

Escrevendo agora. Seu avatar pode aparecer na linha “escrevendo agora” da página inicial se:

- você tem 18 anos ou mais;
- seu perfil está aberto a todos;
- você salvou ou publicou um capítulo nos últimos 7 dias.

Cada rosto leva a um perfil. A linha nunca mostra o que alguém está escrevendo, e o número ao lado é um total. Quando ninguém escreveu, a linha não aparece. As pessoas que você bloqueou nunca veem você ali. Nunca mostramos ninguém com menos de 18 anos.

Está ativado para adultos. Você pode desativar a qualquer momento em Configurações › Privacidade (“Mostrar a mim em Escrevendo agora”). Não guardamos nada de novo para isso além dessa escolha. Base legal: nosso interesse legítimo em mostrar que pessoas reais escrevem aqui. Você pode se opor desativando.

Chaves de acesso. Uma chave de acesso permite entrar com sua impressão digital, seu rosto ou o bloqueio de tela em vez de uma senha. Se você acrescentar uma, guardamos só a chave pública e um nome para ela. A chave pública é um código que nos permite verificar que é você, e não pode ser usada para entrar. O nome permite diferenciar suas chaves de acesso. Sua impressão digital, seu rosto ou seu bloqueio de tela nunca sai do seu dispositivo.

Links e códigos de entrada. Se você entra com um link ou um código, nós o mandamos por e-mail ao endereço da sua conta, pela Brevo. Ele funciona uma vez e vence depois de uma hora.

Onde nos baseamos no interesse legítimo, você pode se opor, como explica “Seus direitos”.

Retirar o consentimento. Só nos baseamos no seu consentimento para extras opcionais. Você pode retirá-lo a qualquer momento escrevendo para {{privacyEmail}} ou pelo Fale conosco. O que fizemos antes de você retirá-lo continua legal. Para que deixemos de usar seus dados para manter sua conta, exclua sua conta.

Abaixo da idade de consentimento digital do seu país. O lugar onde você mora define a idade a partir da qual você pode concordar por conta própria com o uso dos seus dados. É 16 anos na Romênia. “Idades por país” lista os outros países. Abaixo dessa idade, a mãe, o pai ou o responsável legal também precisa concordar. Mandamos a essa pessoa um link por e-mail. Até ela concordar, você só pode ler. A mãe, o pai ou o responsável legal pode retirar o consentimento a qualquer momento. Você passa então a só poder ler, e contamos a vocês dois o que acontece depois.

Proteções para menores de 18 anos. Se você tem menos de 18 anos, suas configurações começam nas opções mais privadas. Adultos nunca podem mandar mensagens a quem tem menos de 16 anos. Se você tem 16 ou 17 anos, as mensagens de adultos ficam desativadas a menos que você as ative, e só você pode fazer isso. Nada no {{productName}} diz a um adulto quantos anos você tem. Você não recebe e-mails de marketing, e as notificações seguem horas de silêncio.

Decisões automáticas. Nunca deixamos um computador sozinho tomar uma decisão sobre você que tenha efeitos legais ou efeitos de gravidade semelhante. Algumas coisas são em parte automáticas, e há sempre uma pessoa disponível:

- A verificação de idade. A estimativa por selfie da Didit decide em que faixa de idade você está. Se o resultado estiver errado, você pode pedir que alguém da nossa equipe verifique sua idade. Essa pessoa pode pedir uma prova de idade.

O que nunca fazemos. Não vendemos seus dados. Não os usamos para escolher anúncios, para ninguém. Só “Porque você leu” faz sugestões para você a partir das histórias que terminou. “Histórias parecidas” usa só totais sem nomes. Uma só opção impede as duas de usarem as histórias que você termina (veja “Sugestões a partir da leitura”).

## 4. Quem mais os vê

**Em resumo**

- A Didit, para a verificação de idade.
- As empresas que hospedam o {{productName}} e enviam nossos e-mails, cada uma com um contrato conosco. A maioria fica na UE.
- Não usamos seus dados para escolher anúncios.

**Texto completo**

Outras pessoas no {{productName}}. Os leitores que suas configurações e classificações permitem veem o que você publica, com seu pseudônimo ou seu nome de usuário. As pessoas com quem você troca mensagens veem suas mensagens. Os membros de um espaço ou de uma turma veem o que você posta nesse espaço, e seu docente vê o que você compartilha com a turma. Se você é adulto e não desativou isso, os visitantes podem ver que você está escrevendo agora (seção 3). Eles nunca veem o que você escreve ali.

Quem escreve vê seus leitores só como totais. Abaixo de cinco leitores, vê “menos de 5”. Ninguém mais vê seu e-mail, sua idade, sua data de nascimento ou o resultado da sua verificação de idade.

Buscadores e ferramentas de IA. Buscadores e ferramentas de IA, como a busca com IA, podem abrir duas coisas, para que as pessoas as encontrem:

- as páginas de entrada das histórias publicadas (título, pseudônimo, sinopse e tags);
- os perfis de membros com 18 anos ou mais.

Essas empresas guardam e usam o que leem segundo as próprias regras. Elas não podem abrir o texto dos seus capítulos, os perfis de membros com menos de 18 anos, suas mensagens nem suas listas de leitura. Nunca damos seus textos a ninguém para treinar IA. Base legal: nosso interesse legítimo em ajudar leitores a encontrar histórias e escritores (RGPD, art. 6(1)(f)).

Nossa equipe. Só quem da equipe precisa dos seus dados para o trabalho pode vê-los. Registramos quando alguém abre algo sensível, como seu e-mail completo, uma mensagem denunciada, uma imagem retida ou sua prova de idade. A equipe só lê mensagens privadas quando elas fazem parte de uma denúncia ou a lei exige. Quando uma pessoa verifica sua idade, essa pessoa da equipe vê sua data de nascimento e qualquer prova de idade que você enviar. Ninguém mais da nossa equipe vê.

Empresas que trabalham para nós. Estas empresas tratam dados seguindo nossas instruções, com um contrato que os protege (um contrato de tratamento de dados). Só a Didit também usa alguns dados para um fim próprio, e a linha dela abaixo diz qual:

- Didit (verificação de idade). Nosso contrato é com a Didit Identity, Inc., uma empresa dos Estados Unidos. A verificação em si acontece na UE (Irlanda) e fica guardada lá. A Didit trata a selfie para verificar sua idade e guarda só o que nosso contrato com ela permite. A Didit também usa alguns dados das verificações para prevenir fraudes, em uma forma que esconde quem você é. Por esse uso, a responsável é a Didit, não nós.
- Supabase (nosso banco de dados, sistema de entrada e armazenamento de arquivos), na UE (Irlanda).
- Cloudflare (hospedagem do site, pelo Cloudflare Pages), uma empresa dos EUA coberta pelo Quadro de Privacidade de Dados UE-EUA.
- Brevo (envio dos nossos e-mails), na UE.
- Google Workspace (nossa caixa de e-mail). O Google recebe os e-mails que você nos manda. Ele está coberto pelo Quadro de Privacidade de Dados UE-EUA.

- Cloudflare Workers AI (busca inteligente). Quando você faz uma busca, a Cloudflare transforma as palavras da busca em números. Ela faz o mesmo com os títulos, as sinopses e as tags públicas das histórias. Isso nos permite encontrar histórias que querem dizer a mesma coisa, mesmo quando as palavras são diferentes ou têm erros. A Cloudflare faz isso só para nós, não guarda nada e nunca treina com isso. Para a busca, nunca mandamos texto de capítulos, mensagens privadas nem nada sobre você. A Cloudflare está coberta pelo Quadro de Privacidade de Dados UE-EUA.
- Cloudflare Workers AI (tradução de denúncias). Quando nossa equipe de moderação não sabe ler o idioma de uma denúncia, ela pode pedir que uma máquina traduza o texto. A Cloudflare recebe o texto denunciado, as observações de quem o denunciou e a reclamação, se houver. Se uma mensagem privada for denunciada, ela também recebe até cinco mensagens anteriores. Não adicionamos nomes de usuário, mas o texto pode conter nomes que alguém escreveu. A Cloudflare faz isso só para nós e nunca treina com isso. Ela não guarda o texto, a menos que a lei ou seus próprios termos exijam. Quem toma a decisão é sempre uma pessoa. A Cloudflare está coberta pelo Quadro de Privacidade de Dados UE-EUA.

Serviços que você escolhe usar. Quando você entra com Google, Microsoft ou Discord, essa empresa recebe dados segundo as próprias regras de privacidade. Nada deles é carregado até você pressionar o botão.

Escolas. Se você está em um espaço de turma, a escola recebe as informações com que o docente trabalha para a turma, como notas e comentários de avaliação.

Sua mãe, seu pai ou seu responsável legal. Se você está abaixo da idade de consentimento digital do seu país, essa pessoa recebe o pedido de consentimento e pode pedir seus dados em seu nome.

Autoridades. Só compartilhamos dados com autoridades quando a lei exige, ou quando a vida ou a segurança de alguém está em risco. Elas podem ser a polícia, promotores, tribunais, a PTS (chamada Digitaliseringsmyndigheten a partir de 1º de janeiro de 2027), a IMY ou outras.

Consultores. Nossos advogados e contadores, quando precisam deles para nos aconselhar, com dever de confidencialidade.

Dados fora da UE. A maior parte dos seus dados fica na UE. A Cloudflare está coberta pelo Quadro de Privacidade de Dados UE-EUA, um conjunto de regras de proteção de dados ao qual empresas dos EUA aderem. Só mandamos dados para fora da UE em dois casos:

- a Comissão Europeia decidiu que o país protege os dados de forma adequada;
- a empresa assinou as cláusulas contratuais padrão da Comissão, que são regras fixas para proteger dados.

Você pode nos pedir uma cópia dessas garantias em {{privacyEmail}}.

Verificações de idade fora da UE. A Didit é uma empresa dos Estados Unidos, mas faz a verificação de idade na UE (Irlanda). Alguns fornecedores da própria Didit, por exemplo de e-mail e de relatórios de erros, ficam nos Estados Unidos. Onde eles tratam dados pessoais, a Didit usa o Quadro de Privacidade de Dados UE-EUA ou as cláusulas contratuais padrão da Comissão.

Anúncios. Não usamos seus dados para escolher anúncios, para ninguém.

## 5. Por quanto tempo os guardamos

**Em resumo**

- Cada tipo de dado tem um prazo próprio, listado abaixo. As denúncias são guardadas por 3 anos depois de fechadas.
- Quando você exclui sua conta, excluímos seus dados e suas histórias, menos o que a lei diz que precisamos guardar. Seus posts nos fóruns ficam, com o nome “Conta excluída”.
- Se ninguém usar uma conta por 5 anos, mandamos um e-mail e a encerramos 30 dias depois. Nós a excluímos da mesma forma 14 dias depois disso. As histórias dela ficam em um arquivo privado por mais 5 anos.

**Texto completo**

Só guardamos dados enquanto precisamos deles. Depois nossos sistemas os excluem automaticamente.

Sua conta

- Dados da conta e do perfil: enquanto você tiver uma conta. Quando você exclui sua conta, nós a desativamos na hora e a excluímos de vez depois de 14 dias, a menos que você mude de ideia.
- O conteúdo e o perfil de uma conta encerrada por um banimento: 12 meses depois do início do banimento (30 dias nos dois casos abaixo), ou em até um mês se você nos pedir que os excluamos. Enquanto uma reclamação, um caso ou uma ordem de uma autoridade estiver em aberto, esperamos com os itens de que ele trata. Se o banimento é mais antigo que esta versão do aviso, os 12 meses começam no dia em que esta versão entra no ar.
- O banimento, o caso sobre ele e o e-mail ilegível: 3 anos depois do início do banimento, ou depois de decidirmos sua reclamação, se isso for mais tarde. Se confirmamos uma imagem sexual de uma criança ou adolescente, 5 anos. Se encerramos a conta só porque você não enviou a prova de idade, 12 meses. Depois os excluímos.
- O registro de que você aceitou os Termos e este aviso, com a versão e a data: nós o guardamos depois que sua conta é excluída, como prova. Nós o excluímos quando ninguém mais puder apresentar uma ação judicial sobre isso.
- Seu ID de usuário nunca é dado a mais ninguém, nem depois que sua conta é excluída.
- Cadastros que nunca terminam: se você não confirmar seu e-mail, mandamos um lembrete depois de 7 dias. Depois de 30 dias excluímos a conta e tudo o que há nela.
- Em um país em que a lei pede a verificação de idade, excluímos a conta e tudo o que há nela se nenhuma verificação der certo em 14 dias e você não tiver enviado a prova de idade. Se você escreveu algo no {{productName}}, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Nos outros países, se pedirmos uma prova de idade porque achamos que sua data de nascimento é falsa e você não a enviar em 14 dias, encerramos a conta. Excluímos a conta, o banimento e o e-mail ilegível depois de 12 meses. Também excluímos a conta e tudo o que há nela se a mãe, o pai ou o responsável legal não concordar em 14 dias. Aqui também, se você escreveu algo, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Se a mãe, o pai ou o responsável legal disser não, nós a excluímos na hora.
- Em uma conta que nós encerramos, excluímos o conteúdo e o perfil depois de 30 dias em dois casos. Isto não trata de contas novas que esperam a resposta da mãe, do pai ou do responsável legal: para elas valem os 14 dias acima. Ou temos bons motivos para achar que você ainda não tem a idade mínima para criar conta no seu país, ou a mãe, o pai ou o responsável legal precisa concordar e não concordou. Mandamos a cópia antes.
- Os 14 dias da verificação de idade começam quando você cria a conta. Eles recomeçam se você se mudar para um país em que a lei pede a verificação, ou quando pedimos uma prova de idade. Se a mãe, o pai ou o responsável legal for enviar a prova, esperamos até o link dessa pessoa vencer.
- Se você ainda não tem a idade para criar conta no seu país, não guardamos nada do que digitou.

Verificação de idade

- Seu resultado, o método e a data: enquanto você tiver uma conta.
- A ligação temporária entre sua conta e sua sessão na Didit: excluída assim que o resultado chega.
- Na Didit: excluímos a verificação, com a foto, assim que temos o resultado. A Didit exclui o que ainda restar em no máximo 30 dias.

Consentimento da mãe, do pai ou do responsável legal

- O registro do consentimento: enquanto a conta existir. Ele diz quem concordou, quando, para que e-mail foi e que versão deste aviso a pessoa viu.

O que você cria

- Histórias, capítulos, comentários e imagens: até você os excluir, ou até sua conta ser excluída. Os itens excluídos saem dos nossos sistemas em até 30 dias.
- Posts nos fóruns: ficam depois que sua conta é excluída, com o nome “Conta excluída”, até que um moderador ou o espaço os remova.
- Pontos em uma turma, e a anotação de quais capítulos você abriu ali: excluídos 30 dias depois que a turma é arquivada, ou quando você sai da turma.
- Mensagens privadas: excluídas quando as duas pessoas tiverem excluído a conversa.
- Cópias em backups: substituídas em até 30 dias.

Segurança das pessoas

- Denúncias, com o nome e o e-mail de quem denunciou: 3 anos depois de a denúncia ser fechada, e então excluídas.
- Decisões de moderação, exposições de motivos e reclamações contra decisões: 3 anos depois de o caso ser fechado, e então excluídos.
- Mensagens privadas denunciadas, com até 20 mensagens antes de cada uma: 3 anos depois da nossa decisão, e então excluídas.
- Conteúdo removido por uma ordem de remoção de conteúdo terrorista: guardado por 6 meses, como a lei exige, a menos que uma autoridade peça mais tempo.
- Conteúdo ligado a um processo judicial em aberto: guardado até o processo acabar.
- Provas guardadas para a polícia em um caso de proteção de crianças e adolescentes: enquanto a polícia ou um tribunal precisar delas para o caso. Depois as excluímos.
- Notas que nossa equipe deixa na sua conta: 3 anos a partir de quando cada nota foi escrita. Guardamos pelo mesmo tempo o registro do que nossa equipe fez.
- Uma suspeita de imagem sexual de uma criança ou adolescente: excluímos a imagem em si na hora e nunca a guardamos. Guardamos as provas por 5 anos. As provas são o caso, a conta e quando a imagem foi enviada e encontrada. Incluem também a impressão digital do arquivo (um hash SHA-256, um código calculado a partir do arquivo) e uma descrição curta de um moderador para a polícia. Só as guardamos por mais tempo se a polícia as pedir dentro desse prazo. Os endereços IP têm um prazo próprio, em “Segurança das contas” abaixo. Se descobrirmos depois que a imagem não mostrava isso, excluímos as provas na hora, com os endereços IP. Só as guardamos se a polícia as tiver pedido. Se já tivermos avisado a polícia, também contamos a ela que nossa decisão estava errada.

Segurança das contas

- O registro dos pedidos do aplicativo: 30 dias.
- O endereço IP completo que a Supabase guarda de uma entrada: até você sair nesse dispositivo. Uma suspeita de imagem sexual de uma criança ou adolescente é a exceção (abaixo).
- Endereços IP ilegíveis: excluídos depois de 30 dias. Uma suspeita de imagem sexual de uma criança ou adolescente é a exceção (abaixo).
- Endereços IP guardados para a polícia, quando nossa equipe confirma uma suspeita de imagem sexual de uma criança ou adolescente: guardamos esses endereços IP, completos e ilegíveis, por 12 meses. Só os guardamos por mais tempo se a polícia os pedir dentro desse prazo. Só quem da equipe cuida da proteção de crianças e adolescentes pode vê-los.
- A lista de dispositivos em que você entrou: um dispositivo fica nela até você sair nele ou sair de todos os dispositivos. A lista desaparece quando você exclui sua conta.

Pedidos e ajuda

- Seus arquivos de download de dados: excluídos 7 dias depois de ficarem prontos.
- Registros de pedidos de dados: 3 anos depois de o pedido ser fechado. Eles dizem o que foi pedido, quando, como verificamos quem pediu e o que mandamos. Não incluem os arquivos.
- Pedidos de ajuda: 2 anos depois de o pedido ser fechado.

Extras opcionais

- A prova para o selo Docente: excluída assim que a verificamos. Guardamos só como você pediu, nossa decisão, a data e quem decidiu.
- Prova de idade: excluída assim que decidimos, em no máximo 30 dias. Guardamos só o resultado, a data e quem decidiu. Se a mãe, o pai ou o responsável legal ajudou, excluímos o e-mail dessa pessoa e o link em até 30 dias depois de o link ser usado ou vencer.
- Seu fuso horário: só o mais recente, até sua conta ser excluída.
- Seus dias de leitura: os minutos de cada dia são excluídos depois de 14 dias. Se você desativar a contagem, excluímos na hora os minutos, a meta e o horário do lembrete.
- Seus dias de escrita: 400 dias. Se sua conta for excluída antes disso, nós os excluímos com ela.
- Certificados: excluídos quando sua conta é excluída. O código do certificado mostra então “não está mais disponível”.

Registros que a lei nos obriga a guardar

- Faturas e registros contábeis, se patrocinadores ou escolas nos pagarem: 7 anos depois do fim do ano a que pertencem. A lei contábil sueca exige isso.

## 6. Seus direitos

**Em resumo**

- Veja seus dados e baixe uma cópia completa em Configurações. Você pode abri-la em outros aplicativos. Também recebe suas histórias como arquivos Word.
- Corrija-os, exclua-os ou oponha-se à forma como os usamos.
- Reclame à IMY, a autoridade sueca de proteção de dados, ou à autoridade do lugar onde mora.

**Texto completo**

Você tem estes direitos sobre seus dados. Usá-los é grátis.

- Ver seus dados e receber uma cópia. Em Configurações, você pode baixar tudo o que pôs no {{productName}}, mais os dados da sua conta e seu ID de usuário. Outros aplicativos conseguem ler o arquivo. Você também pode baixar suas histórias como arquivos Word, um por história ou todas de uma vez.
- Levar seus dados para outro lugar. O mesmo download dá a você seus dados em uma forma que pode levar para outro serviço.
- Corrigi-los. Você mesmo pode mudar a maioria das coisas em Configurações. Para todo o resto, peça a nós.
- Excluí-los. Você pode excluir sua conta e os dados dela em Configurações, em qualquer dispositivo ou no site. Também pode excluir histórias, comentários e posts, um por um, a qualquer momento.
- Limitar como os usamos, por exemplo enquanto verificamos uma reclamação que você fez.
- Opor-se à forma como os usamos, onde nos baseamos no nosso interesse legítimo. Paramos, a menos que tenhamos motivos fortes que a lei aceita.
- Retirar seu consentimento a qualquer momento. Veja “Por que os usamos”.
- Pedir que uma pessoa olhe de novo qualquer decisão tomada com uma ferramenta automática.

Como pedir. Use Configurações, Fale conosco ou {{privacyEmail}}. Respondemos em até um mês. Se um pedido for complicado, podemos precisar de até mais dois meses. Avisamos você dentro do primeiro mês.

Se você pedir de fora da sua conta, primeiro verificamos que você é quem diz ser. Mandamos um link para o e-mail da sua conta ou pedimos que você entre. Nunca mandamos seus dados para nenhum outro endereço.

Se você está abaixo da idade de consentimento digital do seu país. Você pode baixar seus próprios dados na sua própria conta. A mãe, o pai ou o responsável legal também pode pedir em seu nome; primeiro comparamos essa pessoa com o registro do consentimento.

Reclamações. Se você acha que erramos em algo, conte primeiro a nós, se puder. Você sempre pode reclamar à Integritetsskyddsmyndigheten (IMY), a autoridade sueca de proteção de dados (imy.se). Também pode reclamar à autoridade do lugar onde mora ou trabalha, por exemplo a ANSPDCP na Romênia (dataprotection.ro).

## 7. Cookies e armazenamento

**Em resumo**

- Nenhum cookie de rastreamento.
- Só guardamos o que o aplicativo precisa para funcionar no seu dispositivo, como manter sua sessão aberta. Por isso não há aviso de cookies.

**Texto completo**

Não usamos cookies de rastreamento, e não deixamos mais ninguém rastrear você pelo {{productName}}.

O que guardamos no seu dispositivo. Só o que o {{productName}} precisa para funcionar, porque você pediu para usá-lo. Nada disso é um cookie. Sua sessão e as respostas que você dá antes de abrir algumas histórias vão para nossos servidores a cada pedido, para sabermos o que mostrar a você. O resto fica no seu dispositivo até você enviá-lo, ou até nós o salvarmos na sua conta:

- auth-session: mantém sua sessão aberta. Até você sair.
- interface-language: o idioma que você escolheu. Até você mudá-lo.
- theme-preference, theme-look-choice e theme-shown-look: modo claro ou noturno e a aparência que você escolheu, para que a página já abra assim. Até você mudá-los.
- high-contrast e less-motion: suas escolhas de exibição. Até você mudá-las.
- tmc-reading-settings: suas configurações de leitura, como o tamanho do texto e a fonte. Até você mudá-las.
- story-reading-language: a edição de idioma que você escolheu para uma história. Até você limpar o armazenamento do navegador.
- remembered-… (um item para cada tipo de lugar): onde você estava em uma história ou no Story Atlas dela, para que ela abra ali de novo. Guardamos no máximo 200 lugares de cada tipo. Até você limpar o armazenamento do navegador.
- recent-searches: suas últimas buscas, mostradas só a você. Até você limpá-las.
- story-list-sort: como você ordenou uma lista de histórias. Excluído quando você fecha a aba.
- path-after-sign-up: a página à qual levar você de volta depois de criar a conta. Excluído quando você está de volta.
- visitor-said-adult: que você disse ter 18 anos ou mais antes de abrir uma história 18+ sem ter entrado. Até você limpar o armazenamento do navegador.
- forum-thread-draft:… e writing-drafts: um tópico de fórum ou um capítulo que você ainda não terminou de enviar. Nada se perde se a conexão cair. Excluído quando chega a nós.
- tmc-atlas-visits, atlas-storyline-view e atlas-tree-swipe-seen: quais dicas do Story Atlas você viu e a visualização que escolheu. Até você limpar o armazenamento do navegador.
- website-content:…: a última cópia de uma página do site que você abriu, mostrada se a página não carregar. Até uma cópia mais nova substituí-la.
- reader-counted-chapters, forum-counted-threads e tmc-atlas-visit-counted: que esta visita já contou um capítulo, um tópico ou uma visita ao Story Atlas. Assim não contamos nada duas vezes. Excluído quando você fecha a aba.
- closed-notices: os avisos que você fechou no topo da página. Excluído quando você fecha a aba.
- offer-banner-hidden: a oferta que você fechou no topo da página. Até você limpar o armazenamento do navegador.
- joinPrompt.visit e joinPrompt.notNow: se já convidamos você a criar conta, e que você disse “Agora não”. Assim não perguntamos vezes demais. O primeiro é excluído quando você fecha a aba. O segundo fica até você limpar o armazenamento do navegador.
- kept-sketch: o que você escreveu no pequeno editor da página inicial, para que vire um rascunho na sua conta nova. Excluído quando você cria a conta. Não o usamos depois de 30 dias.
- reading-place-before-sign-in: onde você estava em uma história antes de entrar, para que ela chegue à sua biblioteca. Excluído quando você entra. Não o usamos depois de um dia.
- social-sign-up-answers: suas respostas do cadastro, com sua data de nascimento, enquanto você está no Google, na Microsoft ou no Discord. Excluído quando você volta ou fecha a aba.
- visitor-said-mature e visitor-said-historical: que você concordou em abrir uma história com conteúdo adulto ou um documento histórico sem ter entrado. Excluído quando você fecha a aba.
- finish-account-shown-…: que mostramos a você a página Completar a conta nesta visita. Excluído quando você fecha a aba.
- recipe-ticks:… e cook-view:…: os ingredientes que você marcou em uma receita e o passo em que está. As marcas ficam até você limpá-las. Esquecemos o passo depois de 12 horas.
- canva-trip: para qual história você está criando uma capa, enquanto está no Canva. Excluído quando você fecha a aba.
- staleBuildReloadAt: quando a página recarregou pela última vez para buscar uma versão mais nova do {{productName}}. Excluído quando você fecha a aba.
- staff-…: como nossa equipe organizou as próprias páginas. Só a equipe tem isso.

O que não guardamos. Nenhum cookie de publicidade, nenhum cookie de análise e nada que siga você por outros sites. Nossas contagens de visitas são feitas sem cookies.

Como tudo o que guardamos é necessário para o {{productName}} funcionar, a lei não exige que perguntemos antes. Por isso não há aviso de cookies.

Cada novo script ou item guardado é verificado antes de entrar no ar, para que esta lista continue verdadeira.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.4')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'pt', $legal_text$Regras da comunidade$legal_text$,
  $legal_text$## Em resumo

- Escreva com liberdade e trate as pessoas com cuidado.
- Uma história pode mostrar tudo o que uma boa história precisa. Ela não pode ser usada para fazer mal a pessoas reais.
- Mantenha todos em segurança, sobretudo quem tem menos de 18 anos.
- Poste sua própria obra, classifique-a com honestidade e identifique fanfic, paródia e ajuda de IA.
- Denuncie o que está errado. Uma pessoa lê cada denúncia.

## Por que temos regras

O {{productName}} é um lugar para escrever, e histórias sombrias, estranhas e dolorosas também são bem-vindas. As pessoas só postam e dizem o que pensam quando se sentem seguras. Por isso estas regras dão uma liberdade ampla às suas histórias e pedem que você trate as outras pessoas com cuidado.

Elas valem em todo lugar: histórias, capítulos, comentários, fóruns, espaços, perfis, nomes de usuário, imagens e mensagens privadas. Valem da mesma forma para tudo o que você mesmo fez e para tudo o que foi feito com IA. Também valem para as contas da equipe.

## 1. A ficção é livre, as pessoas são reais

**Em resumo**

- As histórias podem explorar violência, crueldade, luto, abuso e crime.
- Uma história não pode sexualizar crianças ou adolescentes, ensinar a causar danos reais nem atacar pessoas reais.

**Texto completo**

Personagens podem odiar, e narradores podem fazer coisas terríveis. Um poema pode falar de desespero e não oferecer consolo. Tudo isso é bem-vindo aqui quando você classifica e identifica com honestidade.

Ideias políticas de todo tipo também são bem-vindas. Você pode discuti-las, criticá-las ou mostrá-las em uma história, também por meio de personagens que acreditam nelas. A mesma regra vale para todos os lados. Você não pode usar uma história, um poema ou um post para espalhar ódio nem para empurrar pessoas na direção dele.

Fazemos uma pergunta sobre conteúdo sombrio. Ele está ali para contar uma história ou para fazer mal? Um conteúdo não é permitido, seja qual for a classificação, quando:

- sexualiza alguém com menos de 18 anos, de qualquer forma (seção 3);
- dá instruções reais e utilizáveis para causar danos graves. São exemplos fabricar armas ou explosivos, métodos de suicídio ou de automutilação, ou esconder abuso;
- elogia grupos terroristas ou extremistas violentos ou ataques reais, ou recruta para eles;
- promove o extremismo pelo extremismo, de qualquer lado;
- incentiva ódio, discriminação ou violência contra pessoas por serem quem são, crimes de ódio incluídos;
- ataca, ameaça ou sexualiza uma pessoa real, ou compartilha informações privadas dela;
- existe só para chocar ou degradar, sem uma história em volta.

## 2. Seja gentil com as pessoas

**Em resumo**

- Fale do texto, não de quem o escreveu.
- Nada de assédio, ameaças ou ódio.

**Texto completo**

Opiniões honestas ajudam quem escreve a crescer. Diga o que funcionou e o que não funcionou, e seja específico. Não ataque a pessoa.

Não é permitido:

- intimidar, assediar, insultar ou juntar outras pessoas para atacar alguém;
- ameaças de qualquer tipo, também “piadas” que soam como ameaças;
- ódio, que quer dizer atacar ou humilhar pessoas por causa da cor da pele, da origem étnica, da nacionalidade, da religião, de uma deficiência, do sexo, da identidade de gênero, da orientação sexual, da idade ou de qualquer característica parecida;
- seguir alguém pelo {{productName}} depois que a pessoa bloqueou você, ou usar outra conta para chegar a ela;
- nomes de usuário, pseudônimos ou avatares que são de ódio, sexuais ou que fingem ser da nossa equipe ou do {{productName}}.

## 3. Mantenha as pessoas em segurança

**Em resumo**

- Nenhum conteúdo sexual que envolva alguém com menos de 18 anos, real ou fictício.
- Nada de aliciamento. Adultos nunca mandam mensagens a menores de 16 anos.
- Nada de informações privadas de alguém sem a permissão da pessoa.

**Texto completo**

O {{productName}} tem leitores e escritores jovens, além de adultos. Manter os jovens em segurança vem primeiro. Nunca permitimos as coisas abaixo, e as denunciamos às autoridades onde a lei manda:

- Conteúdo sexual que envolva alguém com menos de 18 anos, real ou fictício, em palavras ou imagens. As histórias podem falar de abuso ou coerção e do que eles causam às pessoas. Personagens de 16 ou 17 anos podem ter namoros, sentimentos e beijos. A história pode dizer que algo aconteceu entre eles. Mas nenhuma história pode descrever um ato sexual que envolva alguém com menos de 18 anos, nem de forma leve. Nenhuma história pode mostrar alguém com menos de 18 anos de forma erótica. Isso vale também para histórias sobre abuso: diga que aconteceu, mas não descreva o ato. Classifique uma história como Jovens adultos ou Adultos se ela trata de abuso ou coerção, ou diz que algo sexual aconteceu. Acrescente também uma nota de conteúdo.
- Aliciamento: um adulto que tenta construir uma relação privada com alguém com menos de 18 anos. Por exemplo, o adulto pede imagens, detalhes pessoais ou segredo, ou pede que a pessoa vá para outro aplicativo.
- Compartilhar ou ameaçar compartilhar imagens íntimas de alguém.
- Ameaças reais de machucar alguém, ou planos de fazer isso.

Imagens. Você pode enviar qualquer imagem que não mostre nenhuma pessoa real e que nunca mostre nudez nem sexo. Isso vale também para histórias para Adultos e para desenhos.

Informações privadas. Não compartilhe o endereço, o telefone, o e-mail, a escola, o nome real ou as fotos de ninguém sem a permissão da pessoa. Se você tem menos de 18 anos, deixe os seus fora do seu perfil e dos posts públicos.

Mensagens. Adultos nunca podem mandar mensagens a quem tem menos de 16 anos. Se você tem 16 ou 17 anos, as mensagens de adultos ficam desativadas a menos que você as ative. Ninguém no {{productName}} pode ver quantos anos você tem.

Espaços. Os espaços criados por menores de 16 anos são só para menores de 16 anos. Os espaços criados por pessoas com 16 anos ou mais são só para pessoas com 16 anos ou mais. Os espaços de turma são por convite, com o docente e os estudantes juntos.

Automutilação e suicídio. As histórias podem tratar deles com cuidado e com a classificação certa. Nada pode incentivá-los nem mostrar como se faz. Se alguém disser a você que está em perigo, denuncie e vamos ajudar. Se for urgente, ligue para o número de emergência do lugar onde você está (112 em toda a UE).

Golpes e produtos ilegais. Não tente conseguir dinheiro, senhas ou dados pessoais das pessoas. Não venda nem promova nada ilegal, como drogas ou armas.

## 4. Sua própria obra, identificada com honestidade

**Em resumo**

- Não copie os textos de outras pessoas.
- Fanfic, paródia e ficção com pessoas reais têm regras próprias.
- Classifique pela parte mais forte. Uma classificação nunca torna permitido um conteúdo proibido.

**Texto completo**

Poste sua própria obra. Não copie textos nem imagens de outras pessoas para apresentá-los como seus. Citações curtas podem, se você disser o autor e a fonte. Se uma história copia uma obra publicada, os leitores podem denunciá-la como “Copiado de uma obra publicada”. Se confirmarmos, acrescentamos uma nota ou removemos a história.

Fanfic e paródia são bem-vindas quando o texto é seu, não é vendido e não copia trechos longos do original. Identifique-as e não finja que são oficiais.

Ficção com pessoas reais, sobre figuras públicas, é permitida quando está claramente marcada como ficção. Ela nunca pode ser sexual, compartilhar informações privadas nem ter como alvo pessoas que não são públicas.

IA. Diga se a IA ajudou: “Sem IA”, “IA para ideias ou para o esboço” ou “Escrita em parte por IA”.

Classificações. Classifique cada história pela parte mais forte dela. Se tiver dúvida, escolha a classificação mais alta. Se uma classificação for baixa demais, podemos subi-la, e dizemos por quê. Nunca baixamos a sua.

- **Para todos.** Quem pode ler: qualquer pessoa com idade para criar conta, e serve para a aula. Pode ter: violência leve e perigo, alguns palavrões, romance sem detalhes sexuais, temas tristes ou assustadores.
- **Jovens adultos.** Quem pode ler e publicar: quem tem 16 anos ou mais. Pode ter: palavrões fortes, violência mais intensa, sexo mencionado mas não descrito, drogas e álcool. Também pode ter automutilação tratada com cuidado, com uma nota de conteúdo onde for preciso.
- **Adultos.** Quem pode ler e publicar: quem tem 18 anos ou mais. Pode ter: sexo explícito entre adultos, violência gráfica, o gênero Erótico (que sempre define Adultos).
- **Nunca, em nenhuma classificação:** conteúdo sexual que envolva alguém com menos de 18 anos, instruções reais para causar dano, ódio ou assédio a pessoas reais, imagens com nudez ou sexo.

## 5. Jogue limpo

Não finja popularidade nem trapaceie. Não permitimos:

- robôs ou contas extras;
- trocas de leituras, curtidas ou seguidores;
- comprar ou vender leituras, seguidores ou contas;
- spam, correntes ou seguir contas em massa;
- postar a mesma história muitas vezes;
- tags que não combinam com uma história;
- histórias ou posts feitos só para mandar pessoas para outro site.

## 6. Se você vir algo errado

**Em resumo**

- Use Denunciar. Uma pessoa lê cada denúncia.
- Bloqueie qualquer pessoa, a qualquer momento.

**Texto completo**

Cada história, capítulo, comentário, perfil, espaço, tópico, post, imagem e mensagem tem um botão Denunciar. Não tem conta? Use o formulário público de denúncia. Ele recebe todo tipo de denúncia, também sobre direitos autorais e a segurança de uma criança ou adolescente. Confirmamos que recebemos sua denúncia e dizemos o que decidimos.

Você pode bloquear qualquer pessoa no perfil dela ou em uma conversa. Ela não pode mandar mensagens a você, mencionar você nem seguir você. Não contamos a ela.

Nunca dizemos à pessoa que você denuncia quem a denunciou. Você pode denunciar um caso de segurança de uma criança ou adolescente sem dar seu nome.

Se você acha que alguém quebrou as regras, denuncie. Não exponha a pessoa, não a humilhe e não junte outras para atacá-la. Denuncie com honestidade. Denunciar a mesma pessoa várias vezes sem motivo também quebra as regras, e podemos pausar suas denúncias por um tempo.

## 7. Se você quebrar as regras

**Em resumo**

- Quebrar as regras pode encerrar uma conta na hora, sem alerta.
- Quebrar a lei ou as regras de segurança sempre encerra.
- Para todo o resto, em geral alertamos primeiro. Depois de três advertências, a violação seguinte encerra a conta.
- Sempre dizemos por quê, e você pode contestar a decisão.

**Texto completo**

Encerramento na hora. Isto encerra a conta na hora, sem alerta:

- conteúdo sexual que envolva uma criança ou adolescente, ou aliciamento;
- conteúdo terrorista;
- ameaças reais;
- compartilhar imagens íntimas;
- uma data de nascimento falsa;
- esconder onde você está ao criar a conta, por exemplo com uma VPN;
- burlar uma verificação de idade, o consentimento da mãe, do pai ou do responsável legal ou um banimento;
- usar a conta ou a identidade de outra pessoa;
- comprar ou vender contas.

Se antes precisarmos verificar algo, por exemplo uma tradução, suspendemos a conta até terminar de verificar.

Podemos avisar a polícia.

Alertas primeiro. Para o resto destas regras, primeiro tentamos entender o que aconteceu. Olhamos se é grave, se já aconteceu antes, o dano que causou e se parece de propósito. Se o conteúdo estiver bem, não fazemos nada.

Se ele quebra as regras, podemos acrescentar uma etiqueta ou uma nota, subir a classificação ou limitar quem o vê. Também podemos removê-lo, ou remover exatamente a parte que quebra as regras. Cada violação é também uma advertência, e uma advertência fica na conta por 12 meses:

1. Primeira advertência: um alerta, e explicamos o que mudar.
1. Segunda advertência: um alerta e um limite por 7 dias, por exemplo sem comentários nem mensagens.
1. Terceira advertência: um alerta e uma suspensão por 30 dias. Você ainda pode entrar, ler, contestar a decisão e baixar seus dados, mas não pode postar, comentar nem mandar mensagens.
1. Depois de três advertências, a violação seguinte encerra a conta. Você não pode abrir outra enquanto o banimento durar. A seção 15 dos Termos diz por quanto tempo.

Uma violação grave pode pular passos.

Sempre dizemos o que fizemos, por quê e se uma ferramenta automática participou. Você pode pedir que olhemos de novo em até seis meses. Sempre que possível, quem decide é outro moderador. As seções 8 e 9 dos Termos têm todos os detalhes.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'pt', $legal_text$Contato e informações legais$legal_text$,
  $legal_text$## Em resumo

- Usuários: {{contactEmail}} ou Fale conosco em Configurações.
- Autoridades: um só ponto de contato, por e-mail ou pelo formulário de denúncia.
- Ordens de remoção de conteúdo terrorista: pelo formulário de denúncia; agimos em até uma hora.
- Seus dados: {{privacyEmail}}.
- Qualquer pessoa pode denunciar conteúdo ilegal, com ou sem conta.

## 1. Para usuários

**Em resumo**

- Escreva para {{contactEmail}} com uma pergunta, um problema ou uma reclamação. Uma pessoa responde em até um mês.
- Já entrou na conta? Você também pode usar Fale conosco em Configurações, na Ajuda ou no rodapé.
- Idiomas: romeno e inglês.

**Texto completo**

Todos os que usam o {{productName}} podem falar com a gente aqui.

Perguntas, problemas ou reclamações: escreva para {{contactEmail}}. Você não precisa de conta.

Já entrou na conta? Use Fale conosco em Configurações, na Ajuda ou no rodapé. Mandamos um e-mail para confirmar que recebemos a mensagem, com um número de referência. Guarde o número, caso escreva de novo sobre a mesma coisa.

Quem responde é uma pessoa. Nossa equipe lê e responde às mensagens, não só um sistema automático. Respondemos em até um mês, em geral bem antes.

Quer denunciar um conteúdo? Use o botão Denunciar ou o formulário público de denúncia, porque eles chegam na hora aos nossos moderadores.

Idiomas: romeno e inglês.

## 2. Para autoridades

**Em resumo**

- Ponto de contato para autoridades nacionais, a Comissão Europeia e o Comitê Europeu dos Serviços Digitais: {{authoritiesEmail}}.
- Idiomas: romeno, inglês e sueco.

**Texto completo**

Este é nosso ponto único de contato para autoridades segundo o Regulamento dos Serviços Digitais (Regulamento (UE) 2022/2065, artigo 11). Ele é para as autoridades dos países da UE (Estados-Membros), a Comissão Europeia e o Comitê Europeu dos Serviços Digitais.

E-mail: {{authoritiesEmail}}. Também é possível usar nosso formulário de denúncia e escolher “Ordem de remoção de uma autoridade” para enviar uma ordem de remoção.

Dois tipos de ordens podem ser enviados ao mesmo endereço:

- ordens de atuação contra conteúdo ilegal (artigo 9);
- ordens de prestação de informações (artigo 10).

Confirmamos o recebimento e dizemos o que fizemos e quando.

Idiomas: romeno, inglês e sueco.

Quem mantém o {{productName}}, e nosso endereço postal, está em “Quem mantém o {{productName}}” nesta página.

## 3. Ordens de remoção de conteúdo terrorista

**Em resumo**

- Envie ordens de remoção pelo nosso formulário de denúncia. Escolha “Ordem de remoção de uma autoridade”.
- Cumprimos uma ordem de remoção em até uma hora depois de recebê-la.
- Idiomas: romeno, inglês e sueco.

**Texto completo**

Este é nosso ponto de contato para ordens de remoção segundo o Regulamento (UE) 2021/784, artigo 15. Esse regulamento trata do combate à difusão de conteúdos terroristas online.

Como enviar uma ordem: use nosso formulário de denúncia e escolha “Ordem de remoção de uma autoridade”. Não é preciso ter conta. O formulário confirma o recebimento na hora, com o horário em que recebemos a ordem. Se o formulário não estiver disponível, escreva para {{authoritiesEmail}}.

Em até uma hora. Removemos o conteúdo em até uma hora depois de receber uma ordem de remoção, ou desativamos o acesso a ele em todos os países da UE. Alguém da nossa equipe está sempre de plantão para fazer isso.

Depois da remoção, guardamos o conteúdo removido e os dados ligados a ele por seis meses, como o regulamento exige. Avisamos a pessoa que o postou, a menos que a autoridade nos diga para não avisar.

Idiomas: romeno, inglês e sueco.

## 4. Seus dados pessoais

**Em resumo**

- Tudo sobre seus dados: {{privacyEmail}}.

**Texto completo**

Escreva para {{privacyEmail}} sobre tudo o que diz respeito aos seus dados pessoais. Você pode pedir para vê-los, baixá-los, corrigi-los ou excluí-los.

Você também pode fazer a maior parte disso por conta própria em Configurações, ou usar Fale conosco. Respondemos em até um mês.

Com o nosso tamanho, não somos obrigados a nomear um encarregado da proteção de dados. As perguntas sobre seus dados vão para {{privacyEmail}}.

Mais no nosso Aviso de privacidade.

## 5. Denunciar conteúdo ilegal

**Em resumo**

- Qualquer pessoa pode denunciar conteúdo pelo formulário público de denúncia. Você não precisa de conta.

**Texto completo**

Use o formulário público de denúncia se achar que um conteúdo é ilegal ou quebra nossas regras. Você não precisa de conta. Já entrou na conta? Use o botão Denunciar ao lado do conteúdo.

Para uma denúncia de conteúdo ilegal, o formulário pede:

- o link exato;
- por que você acha que é ilegal;
- seu nome e seu e-mail;
- uma declaração de que você denuncia de boa-fé, o que quer dizer que acredita com honestidade que a denúncia é verdadeira.

Você não precisa dar seu nome em denúncias de abuso sexual infantil.

Confirmamos que recebemos sua denúncia. Uma pessoa a lê, e dizemos o que decidimos.

Se alguém está em perigo agora, ligue primeiro para o número de emergência do lugar onde você está (112 na Romênia e em toda a UE). O formulário de denúncia mostra os números de emergência e de apoio do seu país.

As seções 7, 8 e 9 dos Termos explicam como tratamos denúncias.

## 6. Quem mantém o {{productName}}

**Em resumo**

- {{operatorName}}, fundador, como pessoa física.

**Texto completo**

- Mantido por: {{operatorName}}, fundador, como pessoa física.
- Endereço: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Suécia.
- E-mail: {{contactEmail}}, ou Fale conosco.

Nenhuma empresa mantém o {{productName}} hoje. Se uma o assumir no futuro, avisaremos você antes que isso aconteça. O nome, o número de registro, o endereço e o número de IVA dela estarão então aqui.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.2')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'pt', $legal_text$Declaração de acessibilidade$legal_text$,
  $legal_text$## Em resumo

- Nosso objetivo é cumprir as WCAG 2.2 no nível AA, as regras internacionais para sites que todos podem usar.
- Ninguém de fora nos avaliou ainda. Testes automáticos de acessibilidade são feitos a cada mudança.
- Se algo for difícil de usar, conte a nós, e uma pessoa vai responder.
- Nenhum cookie de rastreamento nem script de rastreamento de fora.

## 1. Nosso objetivo

**Em resumo**

- Nosso objetivo é cumprir as WCAG 2.2 no nível AA no site e no aplicativo web agora. Os aplicativos vão buscar o mesmo quando chegarem.

**Texto completo**

Queremos que todos possam ler e escrever no {{productName}}. Isso inclui pessoas que usam um leitor de tela, um teclado, zoom, controle por voz ou outra tecnologia assistiva.

Nosso objetivo são as Diretrizes de Acessibilidade para Conteúdo Web (WCAG) 2.2 no nível AA. Esta declaração cobre o site e o aplicativo web do {{productName}} em {{siteUrl}}. Os aplicativos do {{productName}} ainda não saíram. Eles vão buscar o mesmo nível, e esta declaração vai cobri-los também.

O que fazemos para chegar lá:

- cada tela funciona só com o teclado, com um foco visível;
- cada botão e cada campo tem um nome que leitores de tela conseguem ler;
- cada imagem tem um texto alternativo (uma descrição curta em palavras), que quem escreve precisa acrescentar ao enviar uma;
- o texto e os botões cumprem o contraste de cores das WCAG, no modo claro e no modo noturno;
- o texto é texto de verdade, nunca uma imagem de texto, também nos títulos das capas das histórias;
- cada mudança passa por testes automáticos de acessibilidade antes de entrar no ar.

A lei. O Ato Europeu da Acessibilidade é a Diretiva (UE) 2019/882. Na Romênia é a Lei 232/2022. Na Suécia é a lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Desde 28 de junho de 2025, ele vale para alguns serviços vendidos a consumidores, como lojas online e e-books.

As microempresas (empresas muito pequenas) que prestam serviços estão isentas. Hoje uma só pessoa mantém o {{productName}}, então as regras do Ato para serviços ainda não valem para nós. Buscamos as WCAG 2.2 AA mesmo assim. Muitos dos nossos leitores e escritores são jovens, e todos devem poder participar.

Preparamos esta declaração em 31 de outubro de 2026 e a revisamos pela última vez em 22 de dezembro de 2026.

## 2. O que testamos

**Em resumo**

- Ninguém de fora nos avaliou ainda. Testes automáticos de acessibilidade são feitos a cada mudança.

**Texto completo**

Ainda não tivemos uma auditoria de acessibilidade independente. Uma auditoria é uma avaliação completa feita por alguém de fora da nossa equipe. Vamos publicar os resultados aqui quando os tivermos.

Testes automáticos de acessibilidade (axe) verificam cada mudança antes de ela entrar no ar. Eles verificam as páginas principais nas larguras de celular, tablet e computador, no modo claro e no modo noturno, em romeno e em inglês.

## 3. Falhas conhecidas

**Em resumo**

- Ainda não temos uma lista completa. Se algo for difícil de usar, conte a nós e vamos listá-lo aqui.

**Texto completo**

Ainda não temos uma lista completa. Se encontrar uma barreira, conte a nós. Vamos listá-la aqui com uma data prevista para a correção.

Partes que não controlamos por completo. Algumas partes do {{productName}} vêm de outras empresas, como entrar com Google, Microsoft ou Discord. Escolhemos serviços que levam a acessibilidade a sério. Repassamos a eles qualquer problema que você nos contar.

A página da verificação de idade da Didit, usada só onde a verificação de idade vale, também vem de outra empresa.

## 4. Conte a nós sobre uma barreira

**Em resumo**

- Escreva para {{contactEmail}} ou use o formulário de contato em Configurações.
- Respondemos em até 10 dias úteis.

**Texto completo**

Se algo no {{productName}} é difícil ou impossível de usar para você, conte a nós.

Como falar com a gente:

- escreva para {{contactEmail}};
- ou use Fale conosco em Configurações, na Ajuda ou no rodapé.

Diga qual é a página ou a tarefa, e o que aconteceu. Se quiser, diga que dispositivo e que tecnologia assistiva você usa. Uma pessoa lê cada mensagem. Respondemos em até 10 dias úteis e dizemos o que vamos fazer e quando. Se não pudermos corrigir rápido, ajudamos você a ter o conteúdo ou a fazer a tarefa de outra forma.

Se não ficou satisfeito com nossa resposta, você pode reclamar à autoridade do lugar onde mora. Na Suécia é a PTS (chamada Digitaliseringsmyndigheten a partir de 1º de janeiro de 2027), que verifica a acessibilidade de serviços online. Na Romênia é a ANPC, a autoridade do consumidor. Em outros países, pergunte à autoridade do consumidor.

## 5. Nenhum rastreador

**Em resumo**

- Não usamos cookies de rastreamento nem scripts de rastreamento de fora.
- Cada novo script ou item guardado é verificado antes de entrar no ar.

**Texto completo**

Não usamos cookies de rastreamento nem scripts de rastreamento de fora. Isso também ajuda a acessibilidade. Menos scripts querem dizer páginas mais rápidas e menos janelas no caminho de leitores de tela e teclados.

Não há aviso de cookies, porque só guardamos o que o {{productName}} precisa para funcionar, como manter sua sessão aberta.

Cada novo script, cookie ou item guardado é verificado automaticamente antes de entrar no ar. Se não está na nossa lista aprovada, não entra no ar. Os detalhes estão no nosso Aviso de privacidade, em “Cookies e armazenamento”.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
