/*
 * Migration: the five legal pages in Spanish: Terms of use 1.1, Privacy notice 1.4, Community
 * guidelines 1.1, Contact and company details 1.2 and Accessibility statement 1.1 (story S1-E18-10).
 *
 * Why: a language opens only when its five legal pages are on the site (LEGAL thread, 23 Dec 2026).
 * Each row has the version of the English page it translates and takes that row's time, so every
 * language counts the same. It is not an important change (is_material = false): nobody
 * accepts anything again. The website keeps showing English and Romanian until Spanish opens.
 * Goes live after 20270205101443, which holds the English and Romanian versions.
 * Words by the LANGUAGES thread, checked by LEGAL.
 *
 * How: the output of scripts/build-legal-migration.ts with --languages es, one run for each version
 * number; brand values are {{tokens}} that the Legal centre fills in from src/config/brand.ts. Do not
 * edit the texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and latest_legal_version(). Guarded by supabase/tests/database/675-spanish-content.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'es', $legal_text$Condiciones de uso$legal_text$,
  $legal_text$## En resumen

- Este es el acuerdo entre tú y {{operatorName}}, el fundador que lleva {{productName}}.
- Da tu fecha de nacimiento real al registrarte. Si resulta ser falsa, cerramos la cuenta.
- Lo que escribes sigue siendo tuyo. Nos das un permiso limitado y gratuito para mostrarlo, que termina cuando lo eliminas. Nunca lo usamos para entrenar IA.
- Clasifica tus historias con honestidad y respeta las Normas de la comunidad.
- Una persona lee cada denuncia. Podemos ocultar o limitar contenido o quitar una parte ilícita, pero nunca cambiamos tus palabras, y siempre te decimos por qué.
- Puedes reclamar contra cualquier decisión, y conservas todos los derechos que la ley te da como consumidor.

## En qué creemos

Lo que se escribe es de quien lo escribe. En {{productName}}, cualquiera puede escribir, encontrar lectores y hablar de historias. Nadie tiene que renunciar a su obra, dejarse rastrear ni sentirse en peligro para hacerlo. Estas condiciones dicen qué hacemos, qué no hacemos nunca y qué te pedimos.

## 1. Este acuerdo

**En resumen**

- Estas condiciones, la Política de privacidad y las Normas de la comunidad son un solo acuerdo.
- Las aceptas al crear una cuenta. Quienes visitan el sitio y solo leen aceptan las partes sobre el uso del sitio.

**Texto completo**

Estas condiciones son el acuerdo entre tú y {{operatorName}} (“nosotros”), que lleva {{productName}} como particular. Si más adelante una empresa se hace cargo de {{productName}}, te lo diremos antes de que lo haga. El acuerdo pasa entonces a la empresa con las mismas condiciones. Nuestros datos de contacto están en la página de contacto.

La Política de privacidad y las Normas de la comunidad forman parte de este acuerdo. Algunas funciones tienen sus propias reglas, por ejemplo un concurso o un espacio de clase. Te mostramos esas reglas antes de que uses la función. Se suman a estas condiciones. Nunca te quitan un derecho que te dan estas condiciones.

Si lees {{productName}} sin una cuenta, también se te aplican las secciones 6, 7, 8 y 16.

## 2. Quién puede registrarse

**En resumen**

- La edad mínima para registrarse depende del país en el que vives. La lista “Edades por país”, debajo de estas condiciones, la muestra.
- Te pedimos tu fecha de nacimiento completa. Tiene que ser verdadera. Nadie más en {{productName}} la ve.
- En el Reino Unido, Australia y Brasil, Didit también comprueba tu edad al registrarte. Solo guardamos el resultado.
- Si tu fecha de nacimiento resulta ser falsa, cerramos la cuenta.
- Si no llegas a la edad que tu país fija para dar el consentimiento (16 años en Rumania), tu madre, padre o tutor legal también tiene que decir que sí.

**Texto completo**

Edad. La edad mínima para registrarse depende del país en el que vives. “Edades por país”, debajo de estas condiciones, enumera todas las reglas que aplicamos. Si no llegas a la edad para registrarte, no puedes hacerlo, y no guardamos nada de lo que escribiste. Puedes volver a intentarlo cuando tengas la edad suficiente.

Tu país. No te preguntamos en qué país vives. Lo vemos por tu conexión cuando creas tu cuenta. Después aplicamos a tu cuenta las reglas de ese país. Si te mudas, o si nos equivocamos de país, dínoslo a través de Contáctanos.

No ocultes dónde estás al crear tu cuenta, por ejemplo con una VPN. Si lo haces, puede que apliquemos las reglas del país equivocado. Eso es responsabilidad tuya, no nuestra. De todos modos tienes que respetar las reglas de edad del país en el que vives. Podemos cerrar tu cuenta si descubrimos que ocultaste dónde estabas, con una VPN o de otra forma.

Fuera del Reino Unido, Australia y Brasil, sabemos tu edad por tu fecha de nacimiento. Las protecciones para menores de 18 años de estas condiciones y de las Normas de la comunidad se aplican según la fecha que das.

Tu fecha de nacimiento. Al registrarte, te pedimos tu fecha de nacimiento completa. La usamos para aplicar las reglas de edad el día que corresponde. Estas reglas deciden:

- qué historias puedes ver;
- cuándo se aplican las protecciones para menores de 18 años;
- si tu madre, padre o tutor legal tiene que estar de acuerdo, donde tu país lo exige.

Nadie más en {{productName}} puede ver tu fecha de nacimiento, tu edad ni el resultado de ninguna verificación. No puedes cambiar tu fecha de nacimiento por tu cuenta. Si te equivocaste, escríbenos. La corregimos cuando tenemos la seguridad de que la nueva fecha es correcta.

Tu fecha de nacimiento tiene que ser verdadera. Una fecha de nacimiento falsa incumple estas condiciones. A veces tenemos buenas razones para pensar que una fecha es falsa, por ejemplo por:

- una denuncia;
- algo que publicaste;
- algo que nos dijiste.

Entonces podemos pedirte una prueba de edad, y una persona de nuestro equipo la revisa. Mientras la revisamos, solo puedes leer. Cerramos la cuenta si la fecha era falsa, o si no envías una prueba de edad en 14 días. Se aplican entonces las reglas de cierre de la sección 15. Si envías la prueba más tarde y muestra que la fecha era verdadera, volvemos a abrir la cuenta.

¿Tienes a tu cargo a un menor, como madre, padre o tutor legal? Si crees que se registró con una fecha de nacimiento falsa, escríbenos y actuaremos.

La verificación de edad en el Reino Unido, Australia y Brasil. La ley de estos países pide a las plataformas que comprueben la edad de forma adecuada. Por eso, si te registras desde uno de ellos, Didit comprueba tu edad al crear la cuenta. Te haces una selfie rápida en la página de Didit. Didit estima tu edad a partir de ella.

Solo guardamos el resultado (por ejemplo “18 años o más”), cómo se hizo la verificación y cuándo. Nunca recibimos la foto. Hasta que se supera una verificación, solo puedes leer.

A veces la estimación no coincide con la fecha de nacimiento que diste. Nunca cerramos una cuenta solo por la estimación. Abrimos una solicitud de ayuda y te pedimos una prueba de edad. Envía el documento entero, no una copia tapada ni recortada. Una persona de nuestro equipo lo revisa. La Política de privacidad lo explica en “Prueba de edad”.

Eliminamos la cuenta si no se supera ninguna verificación en 14 días y no has enviado una prueba de edad. Si has escrito algo en {{productName}}, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. Podemos agregar la verificación en más países cuando su ley lo exija. Avisaremos primero a los miembros de allí.

Los 14 días para la verificación de edad empiezan cuando te registras. Empiezan de nuevo si te mudas a un país donde la ley pide la verificación, o cuando te pedimos una prueba de edad. Si es tu madre, padre o tutor legal quien envía la prueba, esperamos hasta que caduque su enlace.

Si no llegas a la edad que tu país fija para dar el consentimiento. En cada país hay una edad por debajo de la cual tu madre, padre o tutor legal también tiene que decir que sí. Es de 16 años en Rumania, 13 en el Reino Unido y 14 en Quebec. Es de 16 en cualquier país que no aparezca en nuestra tabla.

Nos das el correo electrónico de tu madre, padre o tutor legal y le enviamos un enlace. Hasta que esté de acuerdo, solo puedes leer. Si dice que no, o no responde en 14 días, eliminamos la cuenta y sus datos, y te lo decimos. Si no responde y has escrito algo en {{productName}}, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. Tu madre, padre o tutor legal acepta estas condiciones junto contigo.

Miembros que se registraron antes del 12 de diciembre de 2026. La próxima vez que inicies sesión, te pedimos tu fecha de nacimiento completa. También te pedimos que confirmes tu correo electrónico, si no lo has hecho. Hasta que las dos cosas estén hechas, puedes leer, pero no publicar, comentar ni enviar mensajes.

Iniciar sesión con Google, Microsoft o Discord. Estos servicios no nos dicen qué edad tienes, así que la fecha de nacimiento y, donde corresponda, la verificación de edad se aplican igual.

Docentes. Las personas adultas pueden pedir el distintivo Docente si confirman un correo electrónico de una escuela o envían una prueba de que dan clases. Nuestro equipo la revisa y después la elimina. El distintivo te permite crear espacios de clase. No es una comprobación de antecedentes.

## 3. Tu cuenta

**En resumen**

- Una persona, una cuenta. No le des tu contraseña a nadie.
- Avísanos de inmediato si otra persona entra en tu cuenta.
- Las cuentas del equipo están separadas y no se pueden usar como cuentas de miembro.

**Texto completo**

Tu cuenta es solo para ti. No la compartas, no la vendas ni dejes que nadie más la use. Usa un correo electrónico al que tengas acceso, porque lo usamos para mantener segura tu cuenta. Si pierdes ese correo, puede que no podamos devolverte la cuenta.

Mantén segura tu contraseña y usa una distinta de las de tus otras cuentas. Si crees que otra persona entró, cambia tu contraseña, cierra la sesión en todas partes desde Configuración y avísanos. No te haremos responsable de lo que alguien haya hecho después de que nos dijeras que entró.

Eliges un nombre de usuario y puedes agregar un seudónimo. Los dos tienen que respetar las Normas de la comunidad y no pueden hacerse pasar por otra persona, incluido nuestro equipo. Los nombres de usuario que terminan en _{{productName}} son de nuestro equipo. Puedes cambiar tu seudónimo una vez cada 30 días.

Puedes tener una sola cuenta. Si cerramos una cuenta tuya por incumplir las normas, no puedes abrir otra mientras dure la expulsión, a menos que lo aceptemos por escrito. La sección 15 dice cuánto dura una expulsión.

## 4. Lo que escribes sigue siendo tuyo

**En resumen**

- Conservas todos los derechos sobre lo que escribes.
- Nos das un permiso limitado y gratuito para guardarlo y mostrarlo a los lectores que tu configuración permite. Termina cuando eliminas la obra.
- Nunca vendemos ni adaptamos tu obra. Nunca la usamos para entrenar IA, y nunca dejamos que nadie más lo haga.

**Texto completo**

Lo que escribes es tuyo. Conservas los derechos de autor de tus historias, poemas, obras de teatro, ensayos, comentarios, mensajes e imágenes. También conservas tus derechos morales. Eliges el nombre que lleva tu obra, y tu obra se mantiene íntegra.

El permiso que nos das. Cuando guardas o publicas algo en {{productName}}, nos das una licencia con estas condiciones:

- Qué cubre. Podemos guardar tu obra y mostrarla a los lectores que tu configuración permite. Podemos mostrarla en el sitio web de {{productName}} y, cuando existan, en las aplicaciones de {{productName}}. Solo podemos copiarla en la medida en que lo necesita el funcionamiento de {{productName}}. Eso significa nuestra base de datos, nuestras copias de seguridad y las cachés de corta duración (copias temporales que ayudan a que las páginas carguen más rápido).
- Las versiones técnicas que esto necesita. Podemos cambiar el tamaño de las imágenes y ajustar el texto a distintas pantallas. Podemos mostrar la tarjeta de tu historia (portada, título, sinopsis y seudónimo) en estantes, en listas y en vistas previas de enlaces. Podemos dejar que los buscadores vean lo que permiten tu configuración y tu edad. Podemos incluir tu obra en los archivos de exportación que pidas.
- Qué no cubre nunca. No podemos vender tu obra, imprimirla ni hacer un libro electrónico con ella. No podemos traducirla, adaptarla ni modificarla. Hay una excepción. Si alguien denuncia tu obra y nuestro equipo de moderación no puede leer el idioma, una máquina puede traducírsela, solo para que pueda decidir sobre la denuncia. No podemos usarla en publicidad fuera de {{productName}}. No podemos dársela a nadie para que la use con sus propios fines. No podemos usarla, ni dejar que nadie la use, para entrenar o mejorar IA. Si alguna vez queremos algo de esto, te lo pedimos antes, por separado y por escrito.
- No exclusiva, mundial y gratuita. No exclusiva significa que puedes publicar tu obra en cualquier otro lugar. Mundial significa que los lectores pueden verla dondequiera que {{productName}} esté abierto. Gratuita significa que ni tú ni nosotros pagamos por la licencia.
- Empresas que nos ayudan. Algunas empresas alojan y hacen funcionar {{productName}} para nosotros, y la Política de privacidad las enumera. Solo pueden tratar tu obra para hacer ese trabajo para nosotros.
- Cuánto dura. Termina cuando eliminas la obra, o cuando la obra se elimina con tu cuenta. Pueden quedar copias en cachés hasta 7 días y en copias de seguridad hasta 30 días. Solo conservamos una copia más tiempo en dos casos: cuando la ley lo exige, o cuando la necesitamos para una denuncia abierta, un procedimiento judicial o la orden de una autoridad. Entonces la conservamos solo mientras dure eso.
- Quién la tiene: el responsable indicado en la página de contacto. Si más adelante una empresa se hace cargo de {{productName}}, la licencia pasa a ella con las mismas condiciones.

IA y extracción de datos. Reservamos los derechos sobre los textos de los miembros frente a la minería de textos y datos. La minería de textos y datos es el uso de programas para analizar grandes cantidades de texto. Lo declaramos en el formato legible por máquina que reconoce el derecho de la UE, para que los programas también puedan leerlo.

El texto de las historias de los miembros (sus capítulos) está cerrado para todos los rastreadores de IA que conocemos. Nunca se usa para entrenar IA. Toda empresa que trata tu obra para nosotros está obligada por contrato a no usarla para entrenar IA.

Los buscadores y las herramientas de IA pueden abrir la página principal de una historia y los perfiles de los miembros adultos, para que la gente pueda encontrarlos. La página principal muestra el título, el seudónimo de quien escribe, la sinopsis y las etiquetas. Los buscadores y las herramientas de búsqueda con IA también pueden leer el texto de la mayoría de los clásicos de dominio público.

Mensajes en los foros. Cuando eliminas tu cuenta, tus mensajes en los foros se quedan para que las conversaciones se sigan entendiendo, con el nombre “Cuenta eliminada”. La licencia de esos mensajes dura mientras sigan publicados. Elimina un mensaje antes de irte si quieres que desaparezca, o pídenos que quitemos de él tus datos personales.

Tu copia. Puedes descargar tus historias en Word desde Configuración en cualquier momento. Guarda tu propia copia de todo lo que te importe.

Protección contra copias. Desactivamos el clic derecho y la copia en el texto de los capítulos. Eso hace más difícil copiar, pero no puede impedirlo: las capturas de pantalla siguen funcionando.

## 5. Lo que publicas

**En resumen**

- Publica solo lo que escribiste tú o lo que tienes permiso para compartir.
- Clasifica cada historia con honestidad: Todo público, Jóvenes adultos o Adultos.
- Indica si es fan fiction o parodia y si te ayudó la IA.
- Una clasificación nunca hace que se permita un contenido prohibido.

**Texto completo**

Eres responsable de todo lo que publicas, comentas, subes o envías.

Tu propia obra. Publica solo obras que escribiste tú, u obras que tienes derecho a compartir. Las obras de dominio público están bien si lo dices. Las citas cortas están bien para reseñas, críticas, comentarios o parodias, si nombras al autor y la fuente. Copiar lo que escribió otra persona y hacerlo pasar por tuyo es plagio, y lo retiramos.

Fan fiction. Puedes publicar fan fiction, parodias y otras obras basadas en el mundo de otra persona si cumples estas reglas:

- el texto es tuyo;
- no se vende;
- no copia fragmentos largos del original;
- lo indicas al publicar.

Si el titular de unos derechos nos dice que una obra de fans los vulnera, seguimos la sección 7.

Personas reales. Puedes escribir ficción sobre figuras públicas reales si indicas claramente que es ficción. No puedes:

- escribir contenido sexual sobre ninguna persona real;
- poner información privada de personas reales en una historia;
- usar la ficción para acosar, amenazar o ridiculizar a un particular.

Clasificaciones. Clasifica cada historia como Todo público, Jóvenes adultos o Adultos, según su parte más fuerte. La “i” junto a cada clasificación dice para quién es, y también lo dicen las Normas de la comunidad. Los lectores que no llegan a la edad de una clasificación no pueden encontrar ni abrir la historia, y quienes escriben y no llegan a esa edad no pueden publicar con ella. Así que solo los miembros de 18 años o más pueden leer o publicar historias para Adultos. Si creemos que una clasificación es demasiado baja, la subimos y te decimos por qué. Nunca bajamos una clasificación que elegiste. Una clasificación nunca permite algo que prohíben las Normas de la comunidad.

Escribir con IA. Al publicar, elige “Sin IA”, “IA para buscar ideas o hacer el esquema” o “Escrita en parte con IA”. A veces varios lectores denuncian que una historia la escribió una IA y que no se declaró. Si nuestro equipo de moderación lo confirma, la historia recibe la etiqueta “Escrita con IA, sin declararlo” y tú recibes una advertencia. Nunca usamos las puntuaciones de los detectores de IA para decidir, porque se equivocan a menudo.

Imágenes. Puedes subir cualquier imagen que no muestre a una persona real y que nunca contenga desnudos ni contenido sexual. Esto vale también para las historias para Adultos. Podemos revisar las imágenes cuando se suben, y una persona mira cada imagen que se denuncia. Si una imagen muestra a alguien menor de 18 años de forma sexual, la retiramos de inmediato y cerramos la cuenta. También la denunciamos ante las autoridades donde la ley lo exige.

## 6. Lo que nadie puede hacer en {{productName}}

**En resumen**

- No incumplas la ley, las Normas de la comunidad ni los derechos de otras personas.
- No uses bots, extracción automática, cuentas falsas ni lecturas falsas, y no te saltes nuestros límites.
- No hagas denuncias falsas.

**Texto completo**

Tengas o no una cuenta, no puedes:

- publicar ni enviar nada ilegal, ni nada que prohíban las Normas de la comunidad;
- hacerte pasar por otra persona, incluido nuestro equipo;
- enviar spam o mensajes en cadena, seguir cuentas en masa ni hacer publicidad fuera de los lugares que permitimos;
- inflar lecturas, me gusta, seguidores o niveles con bots, cuentas adicionales o intercambios;
- copiar, extraer, rastrear ni descargar contenido de {{productName}} por medios automáticos (los buscadores pueden rastrear lo que permite nuestra configuración);
- usar contenido de {{productName}} para crear un conjunto de datos o entrenar IA;
- saltarte nuestras reglas de edad, funciones de seguridad, bloqueos, límites de frecuencia o una suspensión;
- abrir una cuenta nueva mientras dure tu expulsión;
- dañar, sobrecargar, sondear o atacar {{productName}};
- intentar acceder a datos que no tienes permiso para ver;
- hacer denuncias que sabes que son falsas, ni denunciar lo mismo una y otra vez para acosar a alguien.

Si haces denuncias falsas o repetidas, podemos dejar de atender tus denuncias por un tiempo. Te decimos por qué. Si encuentras un problema de seguridad, avísanos en la dirección de contacto.

## 7. Avisos de derechos de autor y plagio

**En resumen**

- Si alguien publicó tu obra sin permiso, dínoslo con el formulario de denuncia.
- Quien la publicó puede responder. Decidimos según los hechos y se lo decimos a las dos partes.
- Tres infracciones confirmadas de derechos de autor cierran una cuenta.

**Texto completo**

Si crees que algo en {{productName}} vulnera tus derechos de autor u otro derecho, usa el formulario de denuncia. Elige “Copiado de una obra publicada” si el texto viene de un libro o de un artículo. Elige “Derechos de autor” para cualquier otra copia de tu obra, y “Otro motivo” para cualquier otro derecho. Dinos:

- quién eres;
- cuál es tu obra;
- dónde está la copia en {{productName}};
- por qué crees que vulnera tus derechos.

Podemos pedirte una prueba.

Le decimos a quien publicó el texto qué se denunció, y puede responder. Si el aviso es claro y está bien fundado, retiramos u ocultamos la copia. Le enviamos una declaración de motivos, que es un mensaje que dice qué hicimos y por qué (sección 8). Si demuestra que el aviso era incorrecto, volvemos a poner la obra y se lo decimos a las dos partes.

Cada infracción confirmada de derechos de autor es una falta. Una falta dura 12 meses. Una cuenta con tres faltas vigentes se cierra. Un solo caso grave, como subir un libro publicado entero, puede cerrar una cuenta de inmediato. Una falta se quita si prospera una respuesta al aviso o una reclamación.

## 8. Cómo funciona la moderación

**En resumen**

- Una persona lee cada denuncia. Las más graves van primero.
- Cualquier incumplimiento puede cerrar una cuenta de inmediato. Incumplir la ley o las normas de seguridad la cierra siempre.
- Con las Normas de la comunidad, normalmente primero advertimos. Después de tres faltas, el siguiente incumplimiento cierra la cuenta.
- Nunca editamos tus palabras, y siempre te decimos por qué.

**Texto completo**

Nuestro propio equipo modera {{productName}}, en rumano y en inglés. No usamos empresas de moderación externas. No analizamos de forma automática lo que escribes. Actuamos a partir de las denuncias. Si nuestro equipo de moderación no puede leer el idioma de una denuncia, una máquina puede traducírsela. Siempre decide una persona. Cualquiera puede denunciar una historia, un capítulo, un comentario, un perfil, un espacio, un hilo, un mensaje del foro, una imagen o un mensaje privado, con o sin cuenta. Primero atendemos todo lo que pueda poner en riesgo a un menor.

Qué podemos hacer. Si algo incumple la ley, estas condiciones o las Normas de la comunidad, podemos:

- ocultar una historia, un capítulo o un mensaje, o limitar quién puede verlo;
- cambiar su configuración: dónde se puede leer, si los comentarios están activados, su clasificación (solo subirla) y sus avisos;
- corregir sus datos: categoría, etiquetas o idioma;
- quitar una parte ilícita, o los datos personales de alguien. Cortamos exactamente ese fragmento y dejamos una marca visible, “[Retirado por el equipo de moderación]”;
- ocultar una portada (en su lugar se ve una portada automática) u ocultar un título en las pantallas públicas hasta que lo cambies;
- agregar una nota a una historia que confirmamos que fue copiada, o retirarla;
- advertirte, limitar lo que puedes hacer por un tiempo, suspender tu cuenta o cerrarla.

Cómo elegimos. Incumplir estas condiciones o las Normas de la comunidad puede llevar al cierre inmediato de tu cuenta, sin advertencia previa. Lo que hacemos normalmente depende del tipo de norma que incumpliste.

Cierre inmediato. Algunas normas mantienen {{productName}} legal y seguro. Si incumples la ley o una de esas normas, cerramos la cuenta de inmediato, sin advertencia. Esto incluye:

- hacer daño a un menor, o acercarse a él con fines de abuso sexual (grooming);
- contenido terrorista;
- amenazas reales de violencia;
- compartir imágenes íntimas de otra persona;
- dar una fecha de nacimiento falsa;
- ocultar dónde estás al registrarte, por ejemplo con una VPN;
- saltarse una verificación de edad, el consentimiento de la madre, el padre o el tutor legal, o una expulsión;
- usar la cuenta o la identidad de otra persona;
- comprar o vender cuentas.

Si antes tenemos que comprobar algo, por ejemplo una traducción, suspendemos la cuenta hasta haberlo comprobado.

También podemos avisar a la policía.

Primero, advertencias. Las Normas de la comunidad tratan de cómo nos comportamos entre nosotros, de las clasificaciones y los avisos, del spam y del juego limpio. Si incumples una de ellas, primero intentamos entender qué pasó. Normalmente vamos paso a paso. Cada paso es una falta, y una falta se queda en la cuenta durante 12 meses:

1. Primera falta: una advertencia, y te explicamos qué cambiar.
1. Segunda falta: una advertencia y un límite de 7 días, por ejemplo sin comentarios ni mensajes.
1. Tercera falta: una advertencia y una suspensión de 30 días.
1. Después de tres faltas, el siguiente incumplimiento cierra la cuenta.

Un incumplimiento grave puede saltarse pasos.

Lo que nunca hacemos. Nuestro equipo nunca edita tus palabras, ni siquiera si lo pides. Nunca escribimos un título nuevo por ti.

Siempre te lo decimos. Registramos cada paso. Podemos deshacer todos los pasos menos uno: cuando eliminamos una imagen que muestra abuso sexual infantil, desaparece para siempre. Si retiramos o limitamos algo, o limitamos tu cuenta, recibes una declaración de motivos. Te dice:

- qué hicimos;
- los hechos;
- si intervino una herramienta automática;
- la norma o la ley en la que nos basamos;
- cómo impugnar la decisión.

Solo podemos tardar en decírtelo cuando la ley lo exige, por ejemplo durante una investigación policial.

Los mensajes privados no están cifrados de extremo a extremo, lo que significa que técnicamente podemos leerlos. Lo necesitamos para revisar los mensajes denunciados. El equipo solo lee un mensaje privado cuando forma parte de una denuncia o cuando la ley lo exige.

Espacios. Quienes dirigen un espacio y las personas que eligen para moderar cuidan de su propio espacio, y los docentes moderan sus espacios de clase. Nuestro equipo de moderación puede actuar en cualquier espacio, y su decisión va primero.

Autoridades. Cumplimos una orden de retirar contenido terrorista en el plazo de una hora. Si sabemos que la vida o la seguridad de alguien está en riesgo, podemos avisar a la policía o a los servicios de emergencia.

## 9. Reclamar contra una decisión

**En resumen**

- Puedes pedirnos que lo revisemos de nuevo en un plazo de seis meses.
- Si sigues sin estar de acuerdo, puedes acudir a un órgano extrajudicial certificado o a un tribunal.

**Texto completo**

Puedes reclamar contra cualquier decisión sobre tu contenido o tu cuenta. Quien denunció algo también puede reclamar contra nuestra decisión sobre su denuncia. Tienes seis meses. Usa el enlace de nuestro mensaje, o Configuración. Cuando es posible, lo revisa una persona del equipo de moderación que no tomó la primera decisión. Te decimos el resultado y por qué. Si nos equivocamos, deshacemos el paso.

Si estás en la UE, también puedes llevar el litigio a un órgano de resolución extrajudicial de litigios certificado según el Reglamento de Servicios Digitales. Participamos de buena fe. Puedes acudir a un tribunal en cualquier momento.

## 10. Cómo ordenamos y recomendamos

**En resumen**

- Los estantes usan las lecturas, los me gusta, los comentarios, las veces que se comparte y los capítulos terminados de todos.
- Un estante, “Porque leíste”, usa las historias que terminaste. Puedes desactivarlo.
- Los patrocinadores nunca pueden hacer que una historia suba en una lista.

**Texto completo**

La página Leer mezcla estantes como Populares, Nuevas, Terminadas y Nuevas voces, para que los lectores encuentren tanto a quienes empiezan como a los más leídos. El lugar de una historia en Populares depende de las lecturas, los me gusta, los comentarios, las veces que se comparte y cuántos lectores terminan sus capítulos. La actividad reciente cuenta más. Nunca usamos los votos en contra, que son privados. Nuestro equipo elige lo Destacado de la semana.

Solo un estante se basa en lo que lees. “Porque leíste” sugiere historias a partir de las que terminaste. Al principio está activado para los adultos y desactivado para cualquier menor de 18 años. Puedes activarlo o desactivarlo en Configuración › Privacidad. “Historias parecidas” usa solo totales de lo que terminaron muchos lectores, sin nombres. Las categorías y etiquetas que eliges deciden qué estantes ves primero, y puedes cambiarlas en Configuración. Solo ves historias clasificadas para tu edad. La página “Cómo funciona el orden” enumera cada señal con palabras sencillas.

## 11. Publicidad y patrocinadores

**En resumen**

- Hoy no hay publicidad en {{productName}}.
- Si la agregamos, la señalaremos y nunca la personalizaremos. Nunca aparecerá dentro de una historia. Antes actualizaremos estas condiciones.

**Texto completo**

Hoy no hay publicidad ni contenido patrocinado en {{productName}}. Si agregamos publicidad:

- la señalamos como “Publicidad”;
- la elegimos solo por la página que está en pantalla, nunca por nada sobre ti;
- nunca la mostramos dentro del texto de una historia ni en los espacios de clase;
- nunca la mostramos en las páginas de registro, seguridad, legales y de ayuda;
- actualizamos estas condiciones y te lo decimos antes de que empiece.

Los patrocinadores nunca podrán opinar sobre lo que publicamos, ordenamos o retiramos.

## 12. Planes y Pro gratis

**En resumen**

- {{productName}} es gratis. Pro es gratis durante un tiempo para los primeros miembros.
- Pro gratis nunca se convierte por sí solo en un plan de pago.
- Todavía no aceptamos pagos.

**Texto completo**

El tiempo que tienes Pro gratis depende de cómo te registraste:

- si te registraste con un enlace de invitación, 24 meses desde el día en que te registraste;
- si te registras a más tardar el 31 de enero de 2027 (hora de Rumania), 12 meses;
- si se cumplen las dos cosas, el plazo más largo.

Pro gratis no cuesta nada y nunca te pedimos la tarjeta. Nunca se convierte por sí solo en un plan de pago. Cuando termina, tu cuenta vuelve al plan gratis, a menos que tú elijas un plan de pago. En {{productName}} mostramos qué incluye Pro. Te avisamos al menos 30 días antes de que termine tu Pro gratis.

Hoy no aceptamos pagos. Hasta que lo hagamos, todos los miembros tienen gratis todas las funciones de Premium. Premium significa lo que {{productName}} describe como Premium en cada momento. Antes de aceptar pagos, agregaremos las condiciones de los planes de pago y te lo diremos primero. Incluirán tu derecho a desistir en un plazo de 14 días donde la ley lo concede.

## 13. Otros servicios y enlaces

Los enlaces en historias y mensajes llevan a sitios que no controlamos.

## 14. Cuando cambian estas condiciones

**En resumen**

- Avisamos de un cambio importante con al menos 30 días de antelación, y lo aceptas antes de volver a publicar.
- Un cambio nunca se aplica al pasado.

**Texto completo**

Solo cambiamos estas condiciones por una buena razón:

- un cambio en la ley, o la orden de una autoridad;
- una función nueva o retirada;
- un cambio en la forma de llevar {{productName}}, por ejemplo si una empresa se hace cargo;
- un mal uso o un riesgo de seguridad que tenemos que atender;
- para que las condiciones sean más claras.

Si el cambio es importante, te decimos en {{productName}} y por correo electrónico qué cambió y por qué. Te avisamos con al menos 30 días de antelación, a menos que la ley o un riesgo de seguridad exijan hacerlo antes. Puedes seguir leyendo, pero aceptas la nueva versión antes de volver a publicar. Si no quieres aceptarla, puedes descargar tus datos y eliminar tu cuenta.

Un cambio nunca se aplica a lo que pasó antes. La corrección de una errata o una redacción más clara que no cambia el significado vale desde que la publicamos.

Puedes leer estas condiciones en todos los idiomas que ofrece {{productName}}. Todas las versiones tienen la misma validez. Si alguna vez difieren, se aplica la más favorable para ti. Si un resumen y el texto completo parecen contradecirse, se aplica el texto completo y corregimos el resumen.

## 15. Irse, suspensión y cierre

**En resumen**

- Puedes eliminar tu cuenta en cualquier momento, con 14 días para cambiar de idea.
- Podemos suspender o cerrar una cuenta que incumple las normas (sección 8), y te decimos por qué.
- Las cuentas sin uso se cierran a los 5 años.

**Texto completo**

Irse. Puedes eliminar tu cuenta en cualquier momento desde Configuración. La desactivamos de inmediato y la eliminamos definitivamente a los 14 días. Antes de eso puedes cambiar de idea. Las copias de seguridad que todavía la contienen se sobrescriben en los 30 días siguientes. Eliminamos tus historias, capítulos y comentarios con la cuenta. Tus mensajes en los foros se quedan con el nombre “Cuenta eliminada”. Descarga antes tus datos y tus historias si los quieres.

Suspensión. Mientras tu cuenta está suspendida, puedes iniciar sesión, leer, reclamar y descargar tus datos. No puedes publicar, comentar ni enviar mensajes. Te decimos cuánto dura.

Cierre. Si cerramos tu cuenta por incumplir las normas, se queda cerrada. No puedes abrir otra mientras dure la expulsión. Bloqueamos el correo electrónico que usaste. Podemos cerrar cualquier cuenta nueva que creamos, con motivos razonables, que es tuya. Antes de cerrar una cuenta, te lo decimos y te damos la oportunidad de responder. No lo hacemos cuando el daño es grave o la ley nos lo impide.

Cuánto dura una expulsión. Una expulsión dura 3 años. Los 3 años empiezan el día en que cerramos la cuenta. Si reclamas, empiezan el día en que decidimos la reclamación. Si cerramos la cuenta por una imagen sexual de un menor, nunca puedes abrir otra. Si la cerramos solo porque no enviaste una prueba de edad, la expulsión dura 12 meses. Si tenías menos de 18 años cuando te expulsamos, puedes pedirnos que terminemos antes la expulsión. Una persona decide y te dice por qué.

Una copia de tus datos. Cuando cerramos tu cuenta, te enviamos por correo electrónico un enlace a una copia de tus datos, con tus historias incluidas. No tienes que pedirla. De lo que creaste, solo dejamos fuera lo que es ilegal compartir. Te decimos qué dejamos fuera y por qué. La copia tampoco incluye datos sobre otras personas, nuestras notas internas ni algunos datos de seguridad y protección. No aparecen en ninguna descarga de datos. Si la ley o un caso policial nos hace esperar, enviamos la copia más tarde. Si nunca confirmaste tu correo electrónico, escríbenos desde esa dirección y te enviamos el enlace. El enlace funciona hasta 7 días. Si ya no funciona, pídenos uno nuevo.

Qué eliminamos. Eliminamos las historias y todo lo demás de la cuenta cerrada 12 meses después del inicio de la expulsión. Te avisamos por correo electrónico 30 días antes. Lo eliminamos antes, 30 días después de cerrar la cuenta, en dos casos: cuando tenemos buenas razones para pensar que no llegas a la edad para registrarte en tu país, o cuando tu madre, padre o tutor legal tiene que estar de acuerdo y no lo ha hecho. Primero te enviamos la copia. Puedes pedirnos que lo eliminemos antes. Entonces te enviamos primero la copia y lo eliminamos en el plazo de un mes desde tu solicitud. Mientras haya abierta una reclamación, un caso o la orden de una autoridad, esperamos con los elementos de los que trata. Después de eliminar algo, no podemos recuperarlo, aunque ganes una reclamación. La Política de privacidad dice qué conservamos.

Cuentas que nadie usa. Si nadie inicia sesión en una cuenta durante 5 años, la cerramos y la eliminamos. Antes enviamos los correos que describe la Política de privacidad. Después guardamos sus historias, sus capítulos y Story Atlas (no las imágenes) en un archivo privado durante 5 años más. Nadie lee el archivo. Para recuperar las historias, abre una cuenta nueva con el mismo correo electrónico y demuestra que la antigua era tuya. Si eliminas tú tu cuenta, no archivamos nada.

Si cerramos {{productName}}, te lo decimos al menos 60 días antes, para que puedas descargar tus datos y tus historias.

Si un miembro muere. Un familiar o la persona que se ocupa de su herencia puede escribirnos. Cerramos la cuenta y, donde la ley lo permite, le decimos cómo se pueden conservar las historias.

Lo que sigue vigente después del final. Las secciones 4 (para los mensajes en los foros que siguen publicados), 7, 9, 16 y 17 se siguen aplicando después de que termine el acuerdo.

## 16. Nuestra responsabilidad

**En resumen**

- Trabajamos para que {{productName}} sea seguro y funcione, pero a veces puede fallar.
- Somos responsables del daño que causamos, como dice la ley. Tus derechos como consumidor se mantienen.
- Algunos clásicos son documentos históricos que no respaldamos. Los abres porque quieres y respondes de lo que haces con ellos.

**Texto completo**

Trabajamos para que {{productName}} sea seguro, privado y funcione, y para cumplir estas condiciones. No podemos prometer que siempre esté disponible o que no tenga errores. Podemos cambiar o retirar funciones. Si retiramos una que necesitas, te avisamos con tiempo.

La ley da a los consumidores una garantía legal para los servicios digitales, y la conservas. Si {{productName}} no funciona como describen estas condiciones, lo arreglamos. También tienes las soluciones que prevé la ley.

Somos responsables del daño previsible que causamos al incumplir estas condiciones o la ley. Nada en estas condiciones limita:

- nuestra responsabilidad por muerte o lesiones personales;
- nuestra responsabilidad por el daño causado de forma intencionada o por negligencia grave;
- ningún derecho que tengas como consumidor y que la ley no nos deje limitar.

No somos responsables de lo que publican otras personas. Sí actuamos a partir de las denuncias, como explican estas condiciones.

Documentos históricos en la biblioteca. Algunos clásicos de la biblioteca son documentos históricos que expresan ideas que rechazamos. Un ejemplo son los textos políticos extremistas de la extrema derecha o la extrema izquierda. Los alojamos solo para que la gente pueda estudiar y entender la historia. Alojarlos no significa que estemos de acuerdo con ellos ni que los recomendemos.

- Clasificación para Adultos: estas obras están clasificadas para Adultos.
- Confirmación necesaria: tienes que confirmar un aviso antes de leerlas.
- Límites legales: están ocultas en los países donde la ley las prohíbe.
- Tu responsabilidad: leerlas es decisión tuya, y eres responsable de lo que haces con lo que lees. En la medida en que la ley lo permite, no somos responsables de las opiniones, decisiones o actos de ningún lector. Conservamos toda responsabilidad que la ley no nos deja limitar (ver arriba).

## 17. Quejas, la ley y los tribunales

**En resumen**

- Dínoslo primero a nosotros. Respondemos en rumano o en inglés.
- Se aplica la ley sueca, pero conservas la protección como consumidor del país en el que vives y puedes acudir allí a un tribunal.

**Texto completo**

Si algo va mal, dínoslo primero a través de Contáctanos o en la dirección de contacto. Para las decisiones sobre contenido o cuentas, usa las vías de reclamación de la sección 9.

Si no te satisface cómo tratamos una queja, puedes acudir a:

- Allmänna reklamationsnämnden (ARN, la junta sueca de litigios de consumo), o al organismo de consumo del lugar donde vives;
- Konsumentverket (la autoridad sueca de consumo), o a la autoridad de consumo del lugar donde vives, por ejemplo ANPC en Rumania;
- PTS (llamada Digitaliseringsmyndigheten desde el 1 de enero de 2027), la autoridad sueca que supervisa las plataformas en línea, o al coordinador de servicios digitales de tu propio país de la UE, por ejemplo ANCOM en Rumania.

Estas condiciones se rigen por la ley sueca. Vivas donde vivas, en la UE o fuera de ella, conservas la protección de las leyes de consumo obligatorias de tu país. Puedes acudir allí a un tribunal. Nunca pedimos a los consumidores que renuncien al derecho de acudir a un tribunal o de unirse a una demanda colectiva.

Si un tribunal declara inválida una parte de estas condiciones, el resto se sigue aplicando. Si no hacemos cumplir una condición de inmediato, todavía podemos hacerla cumplir más tarde.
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
  legal_documents.id, '1.4', 'es', $legal_text$Política de privacidad$legal_text$,
  $legal_text$## En resumen

- Recopilamos lo menos posible: tu correo electrónico, tu nombre de usuario, tu fecha de nacimiento y lo que decides publicar.
- Lo usamos para llevar tu cuenta, proteger a las personas y cumplir la ley. Nunca lo usamos para elegir anuncios y no te rastreamos.
- Si no llegas a la edad que tu país fija para dar el consentimiento (16 años en Rumania), tu madre, padre o tutor legal también tiene que estar de acuerdo.
- Nos ayudan unas pocas empresas, la mayoría en la UE. Aquí se nombra cada una.
- Puedes ver, descargar, corregir y eliminar tus datos. También puedes reclamar ante IMY, la autoridad sueca de protección de datos, o ante la del lugar donde vives.

## 1. Quién cuida de tus datos

**En resumen**

- {{operatorName}}, el fundador que lleva {{productName}}, es responsable de tus datos.
- Preguntas sobre tus datos: {{privacyEmail}}.

**Texto completo**

{{productName}} lo lleva su fundador, {{operatorName}}, como particular. Si más adelante una empresa se hace cargo, te lo diremos antes de que lo haga. Nuestra dirección postal está en la página de contacto. Somos el “responsable del tratamiento” de tus datos personales. Eso significa que decidimos cómo y por qué se usan, y que tenemos la responsabilidad de cuidarlos.

Cómo contactarnos sobre tus datos: {{privacyEmail}}, o Contáctanos en Configuración. Puedes escribir en rumano o en inglés.

Por nuestro tamaño, no estamos obligados a nombrar un delegado de protección de datos. Las preguntas sobre tus datos van a {{privacyEmail}}.

Espacios de clase. En un espacio de clase, la escuela es responsable de la información que aporta el docente, como el material de clase, las calificaciones y los comentarios. Los estudiantes son dueños de su trabajo, y nosotros somos responsables de todo lo demás en {{productName}}.

Esta política puede cambiar. Si hacemos un cambio importante, te lo decimos en {{productName}} antes de que se aplique. Guardamos todas las versiones anteriores con su fecha. Si quieres leer una, pídenosla.

## 2. Qué recopilamos

**En resumen**

- Tu correo electrónico, tu contraseña, tu fecha de nacimiento, tu nombre de usuario y tu seudónimo, si agregas uno. Guardamos tu contraseña en una forma que nadie puede leer.
- Lo que escribes, comentas y envías en mensajes, y las imágenes que subes.
- En el Reino Unido, Australia y Brasil, el resultado de tu verificación de edad con Didit: superada o no. Nunca la foto.
- Tu país, que tomamos de tu conexión cuando creas tu cuenta. Si te registraste hasta el 12 de diciembre de 2026, puede que lo eligieras tú, con tu provincia o estado. La sección 3 dice para qué lo usamos.
- Solo en Canadá y Estados Unidos: tu provincia o estado, si tiene sus propias reglas de edad. Lo tomamos de tu conexión cuando creas tu cuenta.

**Texto completo**

Recopilamos lo menos posible. Aquí está todo.

Lo que nos das tú:

- Tu cuenta: tu correo electrónico, tu contraseña y tu fecha de nacimiento. Guardamos la contraseña en una forma ilegible que nadie puede leer, ni siquiera nosotros. Nunca te pedimos tu nombre legal.
- Pro, si lo tienes gratis: por qué lo recibiste y la fecha en que termina. El motivo es un enlace de invitación o haberte registrado a más tardar el 31 de enero de 2027. Nadie más en {{productName}} lo ve.
- Tu perfil: tu nombre de usuario, y tu seudónimo y tu biografía si los agregas. Guardamos el avatar dibujado que creas como una lista de las opciones que elegiste. Nunca es una foto, y no se sube nada.
- Tu configuración: el idioma de la interfaz y el aspecto que tiene el sitio para ti (tema, claro o noche, temas de temporada activados o no). También guardamos las categorías y etiquetas que te gustan, y tu provincia o región si eliges una.
- Tu mes de cumpleaños, si agregas uno: solo el mes, nunca el día ni el año. Solo lo ves tú, y lo usamos solo para desearte un feliz mes de cumpleaños. Puedes quitarlo en Configuración en cualquier momento.
- Lo que creas: historias, capítulos, borradores, comentarios, mensajes en los foros, mensajes privados, imágenes y dibujos. También las clasificaciones y los avisos que pones a tus historias.
- Lo que haces: los me gusta, a quién sigues, tu biblioteca y en qué punto de una historia estás, y los votos en contra, que son privados (solo nuestro equipo puede verlos). Las lecturas se cuentan por día como totales, no como una lista de quién leyó qué. Hay una excepción. En una clase que usa puntos, anotamos qué capítulos de la clase abriste, porque solo puedes dar puntos a un capítulo que abriste. Ni tu docente ni el resto de la clase pueden ver esa nota.
- Tus días de escritura: cuántas palabras agregas a tus capítulos cada día. Guardamos solo el número, nunca las palabras. Ningún otro miembro puede verlo.
- Cuando nos contactas: mensajes de ayuda, denuncias que haces, reclamaciones y solicitudes de datos.
- El distintivo Docente, si lo pides: tu correo electrónico de la escuela o la prueba que envías. Eliminamos la prueba en cuanto la hemos revisado.
- La prueba de edad, solo si te la pedimos: un documento como un pasaporte, un documento de identidad o un certificado de nacimiento. Una persona de nuestro equipo lo usa para comprobar tu edad y para nada más. Lo eliminamos en cuanto decidimos, en 30 días como máximo. Si no tienes ningún documento, puede ayudarte tu madre, padre o tutor legal. Entonces tenemos su correo electrónico, su documento de identidad y tu certificado de nacimiento.

Lo que recibimos de otros:

- Didit: el resultado de tu verificación de edad, que es “13 años o más”, “18 años o más” o no superada. También recibimos la fecha y cómo se hizo la verificación (estimación por selfie o revisión de una persona). Didit nunca nos envía la foto. Nuestro servidor lee la edad estimada una vez, para compararla con tu fecha de nacimiento, y nunca la guarda.
- Tu madre, padre o tutor legal, si no llegas a la edad que tu país fija para dar el consentimiento: su correo electrónico y su respuesta. También guardamos la fecha y la versión de esta política que vio.
- Google, Microsoft o Discord, si inicias sesión con ellos: tu correo electrónico. Si lo permites, también recibimos tu nombre (de Discord, tu nombre de usuario). No nos dicen tu edad.
- Tu país: cuando te registras, lo vemos por tu conexión a internet y guardamos solo el código del país. En Canadá y Estados Unidos también vemos tu provincia o estado. Guardamos su código solo si ese lugar tiene sus propias reglas de edad.
- Tu zona horaria, como Europe/Stockholm: la leemos de tu dispositivo cuando usas {{productName}}. Guardamos solo la última. Ningún otro miembro puede verla, y las páginas de nuestro equipo no la muestran.
- Tu dirección IP (el número que identifica tu conexión a internet): cuando creas una cuenta, guardamos la dirección en forma ilegible, durante 30 días, por seguridad. Supabase, que se encarga de nuestro inicio de sesión, también guarda la dirección completa de cada inicio de sesión hasta que cierras la sesión en ese dispositivo. No usamos la dirección completa y no se la mostramos a nadie, con una excepción. Si nuestro equipo confirma una presunta imagen sexual de un menor, conservamos las direcciones IP que tenemos de esa cuenta, para la policía. Si una cuenta expulsada usó la misma dirección ilegible en los últimos 30 días, una persona del equipo de moderación mira la cuenta nueva. No bloqueamos a nadie por eso, porque las escuelas y las familias comparten conexiones.
- Cómo te funciona la aplicación: guardamos una nota cada vez que la aplicación pide algo a nuestros servidores. Dice qué tipo de petición fue, si funcionó, su código de error y cuánto tardó. También dice en qué página estabas, la versión de la aplicación y, si tienes la sesión iniciada, el identificador de tu cuenta. Nunca dice qué enviaste ni qué viste. Solo pueden mirarlo el propietario y los administradores, y registramos cada vez que se miran las peticiones de una persona. Eliminamos las notas a los 30 días.
- Otras personas: denuncias sobre ti o tu contenido y, en un espacio de clase, lo que agrega tu docente.
- Autoridades: órdenes y solicitudes que nos envían.
- Nuestro equipo: notas cortas que las personas del equipo se dejan entre sí en tu cuenta. Por ejemplo, qué preguntaste al equipo de ayuda o qué comprobó el equipo de moderación. Las notas contienen hechos y nunca son públicas. Puedes pedir verlas.

Tu identificador de usuario. Cada cuenta recibe un identificador aleatorio y permanente que une todo lo que creas en {{productName}}. Ningún otro miembro lo ve nunca. Nuestro equipo puede verlo, para encontrar la cuenta correcta. Lo encuentras en las descargas de tus propios datos.

Lo que nunca recopilamos:

- tu nombre legal;
- tu ubicación exacta;
- tus contactos;
- ninguna selfie.

Los diplomas muestran tu seudónimo o tu nombre de usuario. Un docente puede imprimir los diplomas de la clase con nombres reales. Escribe esos nombres al imprimir, y nosotros no los guardamos.

Los únicos documentos de identidad que llegamos a tener son las pruebas de edad, enviadas para que las revise una persona. Los eliminamos en cuanto decidimos (ver “Prueba de edad” más abajo).

Lo que tienes que darnos. Para crear una cuenta necesitamos tu correo electrónico, una contraseña o un enlace de inicio de sesión y tu fecha de nacimiento. Si no llegas a la edad que tu país fija para dar el consentimiento, también necesitamos el acuerdo de tu madre, padre o tutor legal. Sin esto no podemos abrirte una cuenta. Todo lo demás depende de ti.

Verificación de edad en el Reino Unido, Australia y Brasil. Si te registras desde uno de estos países, también necesitas una verificación de edad con Didit.

## 3. Por qué los usamos

**En resumen**

- Para llevar tu cuenta y mostrar tu obra a los lectores.
- Para proteger a las personas, con verificaciones de edad, el consentimiento de madres, padres o tutores y la moderación, que puede incluir la revisión de imágenes.
- Usamos tus datos para darte el servicio que pediste al registrarte, porque la ley lo exige o para mantener {{productName}} seguro. Unos pocos extras opcionales necesitan tu consentimiento. Cada uso y su motivo están en la lista de abajo.

**Texto completo**

La ley dice que necesitamos un motivo válido, llamado “base jurídica”, para cada forma en que usamos tus datos. Estos son los motivos que usamos:

- Contrato: necesitamos los datos para darte lo que pediste al registrarte.
- Obligación legal: una ley nos dice que usemos los datos.
- Consentimiento: tú, o tu madre, padre o tutor legal, dijo que sí.
- Interés legítimo: tenemos una buena razón para usar los datos, y tus derechos no pesan más que ella. Puedes oponerte.
- Intereses vitales: tenemos que proteger la vida o la seguridad de alguien.

Aquí está cada uso y su motivo.

Llevar tu cuenta y mostrar tu obra. Esto incluye:

- crear tu cuenta y darte Pro gratis si te corresponde;
- mostrar tus historias, comentarios y mensajes a los lectores que tu configuración permite;
- los mensajes, las notificaciones, tu biblioteca y tu configuración.

Base jurídica: el contrato entre nosotros. Son las cosas que pediste al aceptar las Condiciones de uso (RGPD, art. 6, apdo. 1, letra b). Si no llegas a la edad que tu país fija para dar el consentimiento, tu madre, padre o tutor legal también tiene que estar de acuerdo.

Tu fecha de nacimiento. La usamos para aplicar las reglas de edad el día que corresponde. Estas reglas deciden qué historias puedes ver y cuándo se aplican las protecciones para menores de 18 años. Donde tu país lo exige, también deciden si tu madre, padre o tutor legal tiene que estar de acuerdo. Pedimos la fecha completa porque el año por sí solo no nos dice el día exacto en que cumples 13, 16 o 18 años.

Base jurídica: el contrato contigo (RGPD, art. 6, apdo. 1, letra b) y nuestras obligaciones legales de proteger a los menores (RGPD, art. 6, apdo. 1, letra c; Reglamento de Servicios Digitales, art. 28).

Comprobar tu edad. La ley exige una verificación de edad real en el Reino Unido, Australia y Brasil. Si te registras desde uno de estos países, Didit comprueba tu edad. Guardamos el resultado, cómo se hizo y cuándo. En otros países no hay selfie. Usamos la fecha de nacimiento que das. Si tenemos buenas razones para pensar que es falsa, te pedimos una prueba de edad (Condiciones de uso, sección 2).

Base jurídica: nuestra obligación legal en esos países. Para la estimación por selfie, es tu consentimiento explícito en la pantalla de Didit (RGPD, art. 9, apdo. 2, letra a)).

Prueba de edad. A veces tenemos que comprobar tu edad a mano. Por ejemplo, puede que una verificación de edad no coincida con la fecha de nacimiento que diste. O puede que tengamos buenas razones para pensar que una fecha de nacimiento es falsa. Entonces abrimos una solicitud de ayuda y te pedimos una prueba de edad. Hasta que decidimos, solo puedes leer.

También te pedimos una prueba de edad si nos dices que tu fecha de nacimiento está mal, la fecha de tu cuenta dice que tienes menos de 18 años y la fecha correcta te da una edad mayor. Mientras lo comprobamos, puedes usar tu cuenta como antes.

Puedes enviar un pasaporte, un documento de identidad o un certificado de nacimiento. Sirve cualquier documento oficial que muestre tu fecha de nacimiento, porque no todas las personas de tu edad tienen documento de identidad. Envía el documento entero, sin partes tapadas ni cortadas, para que podamos saber que es auténtico.

Si no tienes ningún documento, puede ayudarte tu madre, padre o tutor legal. Nos das su correo electrónico y le enviamos un enlace privado. Envía su propio documento de identidad y tu certificado de nacimiento. Usamos los dos solo para confirmar tu edad y que es tu madre, padre o tutor legal. Las reglas de eliminación de abajo también se aplican a sus archivos.

Lo revisa una persona de nuestro equipo. Miramos solo tu fecha de nacimiento y si el documento es auténtico. No copiamos nada más de él, y lo usamos solo para confirmar tu edad. Eliminamos el archivo en cuanto decidimos, en 30 días como máximo. Guardamos solo el resultado, la fecha y quién decidió.

Si corregimos tu fecha de nacimiento, guardamos la nueva fecha en tu cuenta. El registro de nuestro equipo guarda la fecha antigua y la nueva durante 3 años.

Base jurídica: nuestra obligación legal de proteger a los menores (RGPD, art. 6, apdo. 1, letra c; Reglamento de Servicios Digitales, art. 28) y el contrato contigo (RGPD, art. 6, apdo. 1, letra b).

Miembros que se registraron antes del 12 de diciembre de 2026. La próxima vez que inicies sesión, te pedimos tu fecha de nacimiento completa. También te pedimos que confirmes tu correo electrónico, si no lo has hecho. Guardamos el año y el mes junto a la fecha completa, porque algunas de nuestras reglas de edad solo leen esos datos.

Consentimiento de la madre, el padre o el tutor legal por debajo de la edad que tu país fija para darlo. Pedirlo, registrarlo y comprobar con él las solicitudes de la madre, el padre o el tutor legal. Base jurídica: la ley nos exige obtenerlo y poder demostrar que lo obtuvimos.

Sugerir autores a otros lectores. Mostramos tu nombre de usuario o seudónimo, tu avatar y tus historias publicadas en listas como Nuevas voces y A quién seguir. Solo lo hacemos mientras “Sugerir mi perfil y mis historias a otros” está activado en Configuración › Privacidad. Al principio está activado para los adultos y desactivado para cualquier menor de 18 años.

Si no llegas a la edad que tu país fija para dar el consentimiento, tu madre, padre o tutor legal también tiene que decir que sí. Esto es aparte del consentimiento para la cuenta, y puede retirarlo en cualquier momento.

Base jurídica: para los adultos, nuestro interés legítimo en ayudar a los lectores a encontrar a quienes escriben. Puedes desactivarlo en cualquier momento. Para los miembros menores de 18 años, tu consentimiento, porque lo activas tú. Por debajo de la edad que tu país fija para dar el consentimiento, también el consentimiento de tu madre, padre o tutor legal.

Proteger a las personas. Leemos denuncias, moderamos, advertimos, suspendemos, enviamos declaraciones de motivos y tratamos reclamaciones. También revisamos las imágenes cuando se suben, mientras esa revisión está activada. Base jurídica: nuestras obligaciones legales según el derecho de la UE sobre plataformas. También es nuestro interés legítimo en mantener {{productName}} seguro, sobre todo para los más jóvenes.

Proteger a alguien en peligro. Si la vida o la seguridad de alguien está en riesgo, podemos compartir lo necesario con la policía o los servicios de emergencia. Base jurídica: nuestra obligación legal de comunicar amenazas para la vida o la seguridad, y la protección de los intereses vitales de una persona.

Direcciones IP para la policía. Si nuestro equipo confirma una presunta imagen sexual de un menor, conservamos las direcciones IP que tenemos de esa cuenta, para que la policía pueda averiguar quién las usó. Base jurídica: nuestro interés legítimo en proteger a los menores.

Cuentas cerradas por una expulsión. Ocultamos la cuenta y todo lo que contiene a todo el mundo, excepto a nuestro equipo. La conservamos como prueba durante 12 meses, para poder responder a una reclamación. También guardamos una forma ilegible del correo electrónico, para que no se pueda usar para registrarse de nuevo mientras dure la expulsión.

Cuando cerramos tu cuenta, te enviamos por correo electrónico un enlace a una copia de tus datos, con tus historias incluidas. No tienes que pedirla. De lo que creaste, solo dejamos fuera lo que es ilegal compartir. Te decimos qué dejamos fuera y por qué. La copia tampoco incluye datos sobre otras personas, nuestras notas internas ni algunos datos de seguridad y protección. No aparecen en ninguna descarga de datos. Si la ley o un caso policial nos hace esperar, enviamos la copia más tarde. Si nunca confirmaste tu correo electrónico, escríbenos desde esa dirección y te enviamos el enlace. El enlace funciona hasta 7 días. Si ya no funciona, pídenos uno nuevo. Base jurídica de la copia: nuestro contrato contigo, las Condiciones de uso.

Eliminamos tus historias, comentarios, mensajes en los foros, mensajes privados y perfil 12 meses después del inicio de la expulsión. Te avisamos por correo electrónico 30 días antes. La sección 5 nombra dos casos en los que los eliminamos a los 30 días. Si nos pides que los eliminemos antes, te enviamos primero la copia y los eliminamos en el plazo de un mes desde tu solicitud. Después de eliminarlos, no podemos recuperarlos, aunque ganes una reclamación. Conservamos durante más tiempo la expulsión, el caso sobre ella y el correo electrónico en forma ilegible. También conservamos los registros que la sección 5 enumera con su propio plazo. Si la ley nos obliga a conservar algo más tiempo, conservamos solo eso.

Si levantamos la expulsión, eliminamos la dirección ilegible y puedes eliminar la cuenta. Puedes oponerte a lo que conservamos. Entonces una persona examina tus razones y te responde. Base jurídica de lo que conservamos: nuestro interés legítimo en mantener fuera a las personas expulsadas y en mostrar por qué cerramos la cuenta.

Órdenes de las autoridades. Cumplir órdenes de retirada y otras órdenes, y conservar el contenido retirado como exige la ley. Base jurídica: obligación legal.

Seguridad y lucha contra el spam. Direcciones IP en forma ilegible, la dirección IP de cada inicio de sesión, límites de inicio de sesión y límites contra el spam. Base jurídica: nuestro interés legítimo en mantener seguras las cuentas y {{productName}}.

Mantener la aplicación en funcionamiento. El registro de las peticiones de la aplicación (arriba), para encontrar y corregir fallos y para seguir el rastro de un problema que nos cuentas. Base jurídica: nuestro interés legítimo en una aplicación que funcione.

Tu país. No te lo preguntamos. Lo vemos por tu conexión cuando creas tu cuenta, y nunca vemos tu ubicación exacta. Fija las edades que se te aplican: la edad para registrarte y la edad por debajo de la cual tu madre, padre o tutor legal tiene que estar de acuerdo. También lo usamos para ocultar historias que no están disponibles donde estás. Y contamos lecturas, me gusta, comentarios y miembros por país, como totales.

Base jurídica: nuestra obligación legal de aplicar las reglas de edad del lugar donde vives. Para los demás usos, es nuestro interés legítimo en respetar los derechos de autor y mostrar lo que es popular en cada país.

Tu provincia o estado, solo en Canadá y Estados Unidos. Algunas provincias y algunos estados tienen sus propias reglas de edad (ver “Edades por país”). Cuando creas tu cuenta allí, vemos tu provincia o estado por tu conexión, para que se apliquen las edades correctas. Nunca vemos tu ubicación exacta. Lo guardamos solo si ese lugar tiene sus propias reglas de edad, y no lo usamos para nada más.

A veces no podemos saber en qué provincia o estado estás. Entonces se aplican las edades más estrictas de ese país:

- en Canadá, tu madre, padre o tutor legal tiene que estar de acuerdo si tienes menos de 14 años;
- en Estados Unidos, no puedes registrarte si tienes menos de 14 años. Tu madre, padre o tutor legal tiene que estar de acuerdo si tienes menos de 18.

Si nos equivocamos, escríbenos y lo corregiremos. Base jurídica: nuestro interés legítimo en cumplir las leyes de edad del lugar donde vives y en proteger a los menores.

Responderte. Respondemos a solicitudes de ayuda y a solicitudes de datos. Base jurídica de la ayuda: el contrato entre nosotros (RGPD, art. 6, apdo. 1, letra b). Base jurídica de las solicitudes de datos: nuestra obligación legal de responder a las solicitudes sobre tus datos.

Distintivos Docente y diplomas. Comprobar que das clases, e imprimir diplomas con tu seudónimo o nombre de usuario. Base jurídica: tu consentimiento para el distintivo Docente; el contrato contigo para los diplomas (RGPD, art. 6, apdo. 1, letra b).

Conservar los mensajes de los foros después de eliminar una cuenta. Para que las conversaciones se sigan entendiendo, los mensajes se quedan con el nombre “Cuenta eliminada”. Base jurídica: nuestro interés legítimo en que las conversaciones se puedan leer. Puedes pedirnos que quitemos los datos personales que contengan.

Conservar registros por si hay un conflicto. Conservar denuncias y decisiones durante un tiempo limitado después de cerrarlas. Base jurídica: nuestro interés legítimo en poder mostrar qué pasó si se impugna una decisión.

Contar lo que funciona. Contamos estas cosas como totales, sin cookies y sin rastrear a nadie:

- obras, capítulos y comentarios publicados;
- lecturas y capítulos terminados;
- registros, miembros activos y lectores que vuelven;
- personas que agregan palabras a sus capítulos, y cuántas palabras agregan en conjunto;
- minutos pasados en la aplicación y leyendo.

Para contar los miembros activos, guardamos una fecha por miembro: el último día en que usaste la aplicación. Cada día nuevo sustituye al anterior, así que esta fecha nunca se convierte en una lista de días o de páginas. Eliminamos la fecha 35 días después de tu última visita.

Para contar las personas que escriben y las palabras, usamos los días de escritura de todos los miembros. Guardamos solo los totales, y los totales nunca muestran quién escribió. Podemos mostrar los totales de un mes en nuestras páginas, pero solo si al menos cinco miembros escribieron ese mes.

También contamos cuántos miembros tiene cada país. Podemos mostrar ese total en nuestras páginas, solo para países con cinco miembros o más. El total incluye a miembros de todas las edades y nunca muestra el nombre ni la edad de nadie.

Base jurídica: nuestro interés legítimo en saber cómo va {{productName}} y en mostrarlo.

Eliminar cuentas que nadie usa. Para esto guardamos una segunda fecha, aparte de la anterior: el último día en que iniciaste sesión o usaste la aplicación. Cada día nuevo sustituye al anterior. Guardamos esta fecha mientras tengas una cuenta. Mientras nadie usa una cuenta, pasa lo siguiente:

- enviamos un recordatorio por correo una vez al año, y cada 3 meses en el quinto año;
- después de 5 años, te avisamos por correo de que la cuenta se cierra en 30 días;
- el día en que se cierra, enviamos por correo un enlace para descargar una copia de tus datos. El enlace funciona durante 14 días desde ese día, y tienes que iniciar sesión para usarlo;
- después eliminamos la cuenta y todo lo que contiene, igual que cuando la eliminas tú.

Para conservar la cuenta, inicia sesión y usa el sitio en cualquier momento antes de eso. Descargar solo la copia no la conserva. Base jurídica: conservamos datos personales solo mientras hacen falta (RGPD, art. 5, apdo. 1, letra e).

El archivo de historias. Cuando eliminamos una cuenta sin uso, guardamos sus historias, sus capítulos y Story Atlas (no las imágenes) en un archivo privado durante 5 años más. Lo hacemos para que quien las escribió pueda recuperarlas. Nadie lee el archivo, tampoco nuestro equipo. No se archiva nada cuando eliminas tu cuenta tú.

Con las historias guardamos lo que nos permite reconocer a quien las escribió: el año de nacimiento, el seudónimo y el nombre de usuario. También guardamos una forma ilegible del correo electrónico (un hash), nunca la dirección misma.

Para recuperar las historias, abre una cuenta nueva con el mismo correo electrónico y confírmalo. Después da el año de nacimiento, además del seudónimo, el nombre de usuario o el título de una historia. Tres intentos fallidos bloquean el formulario durante un día.

Eliminamos el archivo a los 5 años. Lo eliminamos antes si se recuperan las historias, si nos lo pides o si {{productName}} cierra. Base jurídica del archivo: nuestro interés legítimo, y el de quien escribió las historias, en no perder su obra (RGPD, art. 6, apdo. 1, letra f). Puedes oponerte en cualquier momento.

Sugerencias a partir de lo que lees. Cuando terminas una historia, puede contar para “Historias parecidas”. Esta lista muestra historias que terminaron al menos 5 de los mismos lectores. Usa totales sin nombres. La página Leer también muestra “Porque leíste”, a partir de las historias que terminaste. Está activado para los adultos y desactivado para cualquier menor de 18 años. Puedes activarlo o desactivarlo en Configuración › Privacidad. Base jurídica: nuestro interés legítimo. Para los miembros menores de 18 años, activarlo es su propia decisión.

Tu zona horaria y tus días de lectura. Usamos tu zona horaria para las horas de silencio, los recordatorios, las horas de tus correos y tu gráfico de lectura. No la usamos para nada más. Si no la sabemos, usamos la zona horaria principal de tu país. Si nos pides que contemos tus días de lectura, con o sin racha, también guardamos los minutos que lees cada día, tu objetivo diario y la hora de tu recordatorio. Ningún otro miembro puede verlos. Base jurídica: el contrato contigo. Para las horas de silencio que protegen a los miembros menores de 18 años, es nuestro interés legítimo en dejarlos descansar por la noche.

Tus días de escritura. Te mostramos los días en que escribiste y cuánto llevas en tu mes de escritura. Base jurídica: el contrato contigo.

Escribiendo ahora. Tu avatar puede aparecer en la fila “Escribiendo ahora” de la página de inicio si:

- tienes 18 años o más;
- tu perfil está abierto para cualquiera;
- guardaste o publicaste un capítulo en los últimos 7 días.

Cada cara lleva a un perfil. La fila nunca muestra qué escribe nadie, y el número que está al lado es un total. Cuando nadie ha escrito, la fila no aparece. Las personas que bloqueaste nunca te ven ahí. Nunca mostramos a nadie menor de 18 años.

Está activado para los adultos. Puedes desactivarlo en cualquier momento en Configuración › Privacidad (“Mostrarme en Escribiendo ahora”). No guardamos nada nuevo para esto, aparte de esa opción. Base jurídica: nuestro interés legítimo en mostrar que aquí escriben personas reales. Puedes oponerte desactivándolo.

Llaves de acceso. Una llave de acceso te permite iniciar sesión con la huella, la cara o el bloqueo de pantalla en lugar de una contraseña. Si agregas una, guardamos solo su clave pública y un nombre para ella. La clave pública es un código que nos permite comprobar que eres tú, y no se puede usar para iniciar sesión. El nombre te permite distinguir tus llaves de acceso. Tu huella, tu cara o tu bloqueo de pantalla nunca salen de tu dispositivo.

Enlaces y códigos de inicio de sesión. Si inicias sesión con un enlace o un código, lo enviamos al correo electrónico de tu cuenta a través de Brevo. Funciona una vez y caduca a la hora.

Cuando nos basamos en el interés legítimo, puedes oponerte, como se explica en “Tus derechos”.

Retirar el consentimiento. Nos basamos en tu consentimiento solo para extras opcionales. Puedes retirarlo en cualquier momento escribiendo a {{privacyEmail}} o a través de Contáctanos. Lo que hicimos antes de que lo retiraras sigue siendo lícito. Para que dejemos de usar tus datos para llevar tu cuenta, elimina tu cuenta.

Por debajo de la edad que tu país fija para dar el consentimiento. El lugar donde vives fija la edad desde la que puedes aceptar tú el uso de tus datos. Es de 16 años en Rumania. “Edades por país” enumera los demás países. Por debajo de esa edad, tu madre, padre o tutor legal también tiene que estar de acuerdo. Le enviamos un enlace por correo electrónico. Hasta que esté de acuerdo, solo puedes leer. Tu madre, padre o tutor legal puede retirar su consentimiento en cualquier momento. Entonces solo puedes leer, y les decimos a los dos qué pasa después.

Protecciones para menores de 18 años. Si tienes menos de 18 años, tu configuración empieza con las opciones más privadas. Los adultos nunca pueden enviar mensajes a nadie menor de 16 años. Si tienes 16 o 17 años, los mensajes de adultos están desactivados a menos que los actives, y solo tú puedes hacerlo. Nada en {{productName}} le dice a un adulto qué edad tienes. No recibes correos de marketing, y se aplican horas de silencio a las notificaciones.

Decisiones automáticas. Nunca dejamos que una computadora sola tome una decisión sobre ti que tenga efectos jurídicos o de gravedad parecida. Algunas cosas son en parte automáticas, y siempre hay una persona disponible:

- La verificación de edad. La estimación por selfie de Didit decide en qué grupo de edad estás. Si el resultado es incorrecto, puedes pedir a una persona de nuestro equipo que compruebe tu edad. Puede pedirte una prueba de edad.

Lo que nunca hacemos. No vendemos tus datos. No los usamos para elegir anuncios, para nadie. Solo “Porque leíste” te hace sugerencias a partir de las historias que terminaste. “Historias parecidas” usa solo totales sin nombres. Una sola opción impide que las dos usen las historias que terminas (ver “Sugerencias a partir de lo que lees”).

## 4. Quién más los ve

**En resumen**

- Didit, para la verificación de edad.
- Las empresas que alojan {{productName}} y envían nuestros correos, cada una con un contrato con nosotros. La mayoría está en la UE.
- No usamos tus datos para elegir anuncios.

**Texto completo**

Otras personas en {{productName}}. Los lectores que tu configuración y tus clasificaciones permiten ven lo que publicas, con tu seudónimo o nombre de usuario. Las personas a las que escribes ven tus mensajes. Los miembros de un espacio o de una clase ven lo que publicas allí, y tu docente ve lo que compartes con la clase. Si eres una persona adulta y no lo has desactivado, quienes visitan el sitio pueden ver que estás escribiendo ahora (sección 3). Nunca ven qué escribes ahí.

Quienes escriben ven a sus lectores solo como totales. Por debajo de cinco lectores ven “menos de 5”. Nadie más ve tu correo electrónico, tu edad, tu fecha de nacimiento ni el resultado de tu verificación de edad.

Buscadores y herramientas de IA. Los buscadores y las herramientas de IA, como la búsqueda con IA, pueden abrir dos cosas, para que la gente pueda encontrarlas:

- las páginas principales de las historias publicadas (título, seudónimo, sinopsis y etiquetas);
- los perfiles de los miembros de 18 años o más.

Esas empresas guardan y usan lo que leen según sus propias reglas. No pueden abrir el texto de tus capítulos, los perfiles de los miembros menores de 18 años, tus mensajes ni tus listas de lectura. Nunca le damos a nadie lo que escribes para entrenar IA. Base jurídica: nuestro interés legítimo en ayudar a los lectores a encontrar historias y a quienes las escriben (RGPD, art. 6, apdo. 1, letra f).

Nuestro equipo. Solo pueden ver tus datos las personas del equipo que los necesitan para su trabajo. Lo registramos cuando abren algo delicado, como tu correo electrónico completo, un mensaje denunciado, una imagen retenida o tu prueba de edad. Leen mensajes privados solo cuando los mensajes forman parte de una denuncia o la ley lo exige. Cuando una persona comprueba tu edad, ve tu fecha de nacimiento y cualquier prueba de edad que envíes. Nadie más de nuestro equipo las ve.

Empresas que trabajan para nosotros. Estas empresas tratan datos siguiendo nuestras instrucciones, con un contrato que los protege (un contrato de tratamiento de datos). Solo Didit usa también algunos datos para un fin propio, y su línea de abajo dice cuál:

- Didit (verificación de edad). Nuestro contrato es con Didit Identity, Inc., una empresa de Estados Unidos. La verificación se hace en la UE (Irlanda) y se guarda allí. Didit trata la selfie para comprobar tu edad y guarda solo lo que permite nuestro contrato con ella. Didit también usa algunos datos de las verificaciones para prevenir el fraude, en una forma que oculta quién eres. De ese uso es responsable Didit, no nosotros.
- Supabase (nuestra base de datos, el inicio de sesión y el almacenamiento de archivos), en la UE (Irlanda).
- Cloudflare (alojamiento del sitio web, con Cloudflare Pages), una empresa de Estados Unidos incluida en el Marco de Privacidad de Datos UE-EE. UU.
- Brevo (envío de nuestros correos), en la UE.
- Google Workspace (nuestro buzón de correo). Google recibe los correos que nos envías. Está incluida en el Marco de Privacidad de Datos UE-EE. UU.

- Cloudflare Workers AI (búsqueda inteligente). Cuando buscas, Cloudflare convierte las palabras de tu búsqueda en números. Hace lo mismo con los títulos, las sinopsis y las etiquetas públicas de las historias. Esto nos permite encontrar historias que significan lo mismo, aunque las palabras sean distintas o tengan faltas. Cloudflare lo hace solo para nosotros, no guarda nada y nunca entrena con ello. Para la búsqueda, nunca enviamos texto de los capítulos, mensajes privados ni nada sobre ti. Cloudflare está incluida en el Marco de Privacidad de Datos UE-EE. UU.
- Cloudflare Workers AI (traducción de denuncias). Cuando nuestro equipo de moderación no puede leer el idioma de una denuncia, puede pedir que una máquina traduzca el texto. Cloudflare recibe el texto denunciado, las notas de las personas que lo denunciaron y la reclamación, si la hay. Si se denuncia un mensaje privado, también recibe hasta cinco mensajes anteriores. No agregamos nombres de usuario, pero el texto puede contener nombres que alguien escribió. Cloudflare lo hace solo para nosotros y nunca entrena con ello. No guarda el texto, salvo que la ley o sus propias condiciones lo exijan. La decisión siempre la toma una persona. Cloudflare está incluida en el Marco de Privacidad de Datos UE-EE. UU.

Servicios que decides usar. Cuando inicias sesión con Google, Microsoft o Discord, esa empresa recibe datos según sus propias reglas de privacidad. No se carga nada de ellas hasta que pulsas su botón.

Escuelas. Si estás en un espacio de clase, la escuela recibe la información que el docente maneja para la clase, como las calificaciones y los comentarios.

Tu madre, padre o tutor legal. Si no llegas a la edad que tu país fija para dar el consentimiento, recibe la solicitud de consentimiento y puede pedir tus datos en tu nombre.

Autoridades. Compartimos datos con las autoridades solo cuando la ley lo exige, o cuando la vida o la seguridad de alguien está en riesgo. Pueden ser la policía, la fiscalía, los tribunales, PTS (llamada Digitaliseringsmyndigheten desde el 1 de enero de 2027), IMY u otras.

Asesores. Nuestros abogados y contables, cuando los necesitan para asesorarnos, con deber de confidencialidad.

Datos fuera de la UE. La mayor parte de tus datos se queda en la UE. Cloudflare está incluida en el Marco de Privacidad de Datos UE-EE. UU., un conjunto de reglas de protección de datos al que se adhieren empresas de Estados Unidos. Solo enviamos datos fuera de la UE en dos casos:

- la Comisión Europea ha decidido que el país protege los datos de forma adecuada;
- la empresa ha firmado las cláusulas contractuales tipo de la Comisión, que son reglas fijas para proteger los datos.

Puedes pedirnos una copia de estas garantías en {{privacyEmail}}.

Verificaciones de edad fuera de la UE. Didit es una empresa de Estados Unidos, pero hace la verificación de edad en la UE (Irlanda). Algunos proveedores de Didit, por ejemplo para el correo y los informes de errores, están en Estados Unidos. Cuando tratan datos personales, Didit usa el Marco de Privacidad de Datos UE-EE. UU. o las cláusulas contractuales tipo de la Comisión.

Publicidad. No usamos tus datos para elegir anuncios, para nadie.

## 5. Cuánto tiempo los conservamos

**En resumen**

- Cada tipo de datos tiene su propio plazo, indicado abajo. Las denuncias se conservan 3 años después de cerrarlas.
- Cuando eliminas tu cuenta, eliminamos tus datos y tus historias, salvo lo que la ley dice que tenemos que conservar. Tus mensajes en los foros se quedan, con el nombre “Cuenta eliminada”.
- Si nadie usa una cuenta durante 5 años, te escribimos por correo y la cerramos 30 días después. La eliminamos de la misma forma 14 días después de eso. Sus historias se quedan en un archivo privado durante 5 años más.

**Texto completo**

Conservamos los datos solo mientras los necesitamos. Después, nuestros sistemas los eliminan de forma automática.

Tu cuenta

- Datos de la cuenta y del perfil: mientras tengas una cuenta. Cuando eliminas tu cuenta, la desactivamos de inmediato y la eliminamos definitivamente a los 14 días, a menos que cambies de idea.
- El contenido y el perfil de una cuenta cerrada por una expulsión: 12 meses después del inicio de la expulsión (30 días en los dos casos de abajo), o en el plazo de un mes si nos pides que los eliminemos. Mientras haya abierta una reclamación, un caso o la orden de una autoridad, esperamos con los elementos de los que trata. Si la expulsión es anterior a esta versión de la política, los 12 meses empiezan el día en que esta versión se publica.
- La expulsión, el caso sobre ella y el correo electrónico en forma ilegible: 3 años después del inicio de la expulsión, o después de que decidamos tu reclamación si es más tarde. Si confirmamos una imagen sexual de un menor, 5 años. Si cerramos la cuenta solo porque no enviaste una prueba de edad, 12 meses. Después los eliminamos.
- El registro de que aceptaste las Condiciones de uso y esta política, con la versión y la fecha: lo conservamos después de eliminar tu cuenta, como prueba. Lo eliminamos cuando ya nadie puede presentar una reclamación judicial sobre ello.
- Tu identificador de usuario nunca se le da a nadie más, ni siquiera después de eliminar tu cuenta.
- Registros que no se completan: si no confirmas tu correo electrónico, te lo recordamos a los 7 días. A los 30 días eliminamos la cuenta y todo lo que contiene.
- En un país donde la ley pide la verificación de edad, eliminamos la cuenta y todo lo que contiene si no se supera ninguna verificación en 14 días y no has enviado una prueba de edad. Si has escrito algo en {{productName}}, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. En otros países, si te pedimos una prueba de edad porque creemos que tu fecha de nacimiento es falsa y no la envías en 14 días, cerramos la cuenta. La eliminamos, junto con la expulsión y el correo electrónico en forma ilegible, a los 12 meses. También eliminamos la cuenta y todo lo que contiene si tu madre, padre o tutor legal no da su acuerdo en 14 días. También aquí, si has escrito algo, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. Si tu madre, padre o tutor legal dice que no, la eliminamos de inmediato.
- En una cuenta que cerramos nosotros, eliminamos el contenido y el perfil a los 30 días en dos casos. Esto no trata de las cuentas nuevas que esperan la respuesta de una madre, un padre o un tutor legal: para ellas valen los 14 días de arriba. Los dos casos son: tenemos buenas razones para pensar que no llegas a la edad para registrarte en tu país, o tu madre, padre o tutor legal tiene que estar de acuerdo y no lo ha hecho. Primero te enviamos la copia.
- Los 14 días para la verificación de edad empiezan cuando te registras. Empiezan de nuevo si te mudas a un país donde la ley pide la verificación, o cuando te pedimos una prueba de edad. Si es tu madre, padre o tutor legal quien envía la prueba, esperamos hasta que caduque su enlace.
- Si no llegas a la edad para registrarte en tu país, no guardamos nada de lo que escribiste.

Verificación de edad

- Tu resultado, su método y su fecha: mientras tengas una cuenta.
- El vínculo temporal entre tu cuenta y tu sesión de Didit: se elimina en cuanto llega el resultado.
- En Didit: eliminamos la verificación, con su foto, en cuanto tenemos el resultado. Didit elimina todo lo que quede a los 30 días como máximo.

Consentimiento de la madre, el padre o el tutor legal

- El registro del consentimiento: mientras exista la cuenta. Dice quién dio su acuerdo, cuándo, a qué correo electrónico se envió y qué versión de esta política vio.

Lo que creas

- Historias, capítulos, comentarios e imágenes: hasta que los eliminas, o hasta que se elimina tu cuenta. Lo eliminado se quita de nuestros sistemas en 30 días.
- Mensajes en los foros: se quedan después de eliminar tu cuenta, con el nombre “Cuenta eliminada”, hasta que los retira el equipo de moderación o el espacio.
- Los puntos en una clase, y la nota de qué capítulos abriste allí: se eliminan 30 días después de archivar la clase, o cuando sales de la clase.
- Mensajes privados: se eliminan cuando las dos personas han eliminado la conversación.
- Copias de seguridad: se sobrescriben en 30 días.

Seguridad de las personas

- Las denuncias, con el nombre y el correo electrónico de quien denunció: 3 años después de cerrar la denuncia, y después se eliminan.
- Decisiones de moderación, declaraciones de motivos y reclamaciones: 3 años después de cerrar el caso, y después se eliminan.
- Mensajes privados denunciados, con hasta 20 mensajes anteriores a cada uno: 3 años después de que decidamos, y después se eliminan.
- Contenido retirado tras una orden de retirar contenido terrorista: se conserva 6 meses, como exige la ley, a menos que una autoridad pida más tiempo.
- Contenido de un procedimiento judicial abierto: se conserva hasta que termina el procedimiento.
- Pruebas conservadas para la policía en un caso de protección de menores: mientras la policía o un tribunal las necesiten para el caso. Después las eliminamos.
- Notas que nuestro equipo deja en tu cuenta: 3 años desde que se escribió cada nota. Conservamos el registro de lo que hizo nuestro equipo durante el mismo tiempo.
- Una presunta imagen sexual de un menor: eliminamos la imagen misma de inmediato y nunca la conservamos. Conservamos las pruebas durante 5 años. Las pruebas son el caso, la cuenta, y cuándo se subió y se encontró la imagen. También incluyen la huella digital del archivo (un hash SHA-256, un código calculado a partir del archivo) y una descripción corta para la policía hecha por el equipo de moderación. Las conservamos más tiempo solo si la policía las pide dentro de ese plazo. Las direcciones IP tienen su propio plazo, en “Seguridad técnica”, más abajo. Si después descubrimos que la imagen no mostraba eso, eliminamos las pruebas de inmediato, con las direcciones IP. Las conservamos solo si la policía las ha pedido. Si ya se lo hemos comunicado a la policía, también le decimos que nuestra decisión fue incorrecta.

Seguridad técnica

- El registro de las peticiones de la aplicación: 30 días.
- La dirección IP completa que Supabase guarda de un inicio de sesión: hasta que cierras la sesión en ese dispositivo. Una presunta imagen sexual de un menor es la excepción (abajo).
- Direcciones IP en forma ilegible: se eliminan a los 30 días. Una presunta imagen sexual de un menor es la excepción (abajo).
- Direcciones IP conservadas para la policía, cuando nuestro equipo confirma una presunta imagen sexual de un menor: conservamos estas direcciones IP, completas y en forma ilegible, durante 12 meses. Las conservamos más tiempo solo si la policía las pide dentro de ese plazo. Solo pueden verlas las personas del equipo que se ocupan de la protección de menores.
- La lista de dispositivos con tu sesión iniciada: un dispositivo sigue en ella hasta que cierras la sesión allí o en todas partes. La lista desaparece cuando eliminas tu cuenta.

Solicitudes y ayuda

- Los archivos de descarga de tus datos: se eliminan 7 días después de estar listos.
- Registros de solicitudes de datos: 3 años después de cerrar la solicitud. Dicen qué se pidió, cuándo, cómo comprobamos quién lo pidió y qué enviamos. No incluyen los archivos.
- Solicitudes de ayuda: 2 años después de cerrar la solicitud.

Extras opcionales

- La prueba para el distintivo Docente: se elimina en cuanto la hemos revisado. Guardamos solo cómo lo pediste, nuestra decisión, la fecha y quién decidió.
- La prueba de edad: se elimina en cuanto hemos decidido, en 30 días como máximo. Guardamos solo el resultado, la fecha y quién decidió. Si te ayudó tu madre, padre o tutor legal, eliminamos su correo electrónico y el enlace en los 30 días siguientes a que se use o caduque el enlace.
- Tu zona horaria: solo la última, hasta que se elimina tu cuenta.
- Tus días de lectura: los minutos de cada día se eliminan a los 14 días. Si desactivas el conteo de días, eliminamos de inmediato los minutos, el objetivo y la hora del recordatorio.
- Tus días de escritura: 400 días. Si tu cuenta se elimina antes, los eliminamos con ella.
- Diplomas: se eliminan cuando se elimina tu cuenta. El código del diploma muestra entonces “ya no está disponible”.

Registros que la ley nos obliga a conservar

- Facturas y registros contables, si nos pagan patrocinadores o escuelas: 7 años después del final del año al que pertenecen. Lo exige la ley sueca de contabilidad.

## 6. Tus derechos

**En resumen**

- Ver tus datos y descargar una copia completa desde Configuración. Puedes abrirla en otras aplicaciones. También recibes tus historias en Word.
- Corregirlos, eliminarlos u oponerte a cómo los usamos.
- Reclamar ante IMY, la autoridad sueca de protección de datos, o ante la del lugar donde vives.

**Texto completo**

Tienes estos derechos sobre tus datos. Usarlos es gratis.

- Ver tus datos y recibir una copia. En Configuración puedes descargar todo lo que has puesto en {{productName}}, además de los datos de tu cuenta y tu identificador de usuario. Otras aplicaciones pueden leer el archivo. También puedes descargar tus historias en Word, una por historia o todas a la vez.
- Llevarte tus datos a otro lugar. La misma descarga te da tus datos en un formato que puedes pasar a otro servicio.
- Corregirlos. Puedes cambiar tú la mayoría de las cosas en Configuración. Para todo lo demás, pídenoslo.
- Eliminarlos. Puedes eliminar tu cuenta y sus datos desde Configuración, en cualquier dispositivo o en el sitio web. También puedes eliminar historias, comentarios y mensajes sueltos en cualquier momento.
- Limitar cómo los usamos, por ejemplo mientras comprobamos una queja que has presentado.
- Oponerte a cómo los usamos, cuando nos basamos en nuestro interés legítimo. Dejaremos de hacerlo, a menos que tengamos razones de peso que la ley acepta.
- Retirar tu consentimiento en cualquier momento. Ver “Por qué los usamos”.
- Pedir que una persona vuelva a examinar cualquier decisión tomada con una herramienta automática.

Cómo pedirlo. Usa Configuración, Contáctanos o {{privacyEmail}}. Respondemos en el plazo de un mes. Si una solicitud es complicada, puede que necesitemos hasta dos meses más. Te lo diremos dentro del primer mes.

Si lo pides desde fuera de tu cuenta, primero comprobamos que eres quien dices ser. Enviamos un enlace al correo electrónico de tu cuenta o te pedimos que inicies sesión. Nunca enviamos tus datos a ninguna otra dirección.

Si no llegas a la edad que tu país fija para dar el consentimiento. Puedes descargar tus propios datos desde tu propia cuenta. Tu madre, padre o tutor legal también puede pedirlos en tu nombre; primero lo comprobamos con el registro del consentimiento.

Quejas. Si crees que nos equivocamos en algo, dínoslo primero si puedes. Siempre puedes reclamar ante Integritetsskyddsmyndigheten (IMY), la autoridad sueca de protección de datos (imy.se). También puedes reclamar ante la autoridad del lugar donde vives o trabajas, por ejemplo ANSPDCP en Rumania (dataprotection.ro).

## 7. Cookies y almacenamiento

**En resumen**

- Sin cookies de rastreo.
- Guardamos en tu dispositivo solo lo que la aplicación necesita para funcionar, como mantener tu sesión iniciada. Por eso no hay un aviso de cookies.

**Texto completo**

No usamos cookies de rastreo, y no dejamos que nadie más te rastree a través de {{productName}}.

Qué guardamos en tu dispositivo. Solo lo que {{productName}} necesita para funcionar, porque pediste usarlo. Nada de ello es una cookie. Tu inicio de sesión y las respuestas que das antes de abrir algunas historias van a nuestros servidores con cada petición, para que sepamos qué mostrarte. Lo demás se queda en tu dispositivo hasta que lo envías, o hasta que lo guardamos en tu cuenta:

- auth-session: mantiene tu sesión iniciada. Hasta que cierras la sesión.
- interface-language: el idioma que elegiste. Hasta que lo cambias.
- theme-preference, theme-look-choice y theme-shown-look: el modo claro o noche y el aspecto que elegiste, para que la página se abra así. Hasta que los cambias.
- high-contrast y less-motion: tus opciones de pantalla. Hasta que las cambias.
- tmc-reading-settings: tu configuración de lectura, como el tamaño y el tipo de letra. Hasta que la cambias.
- story-reading-language: la edición de idioma que elegiste para una historia. Hasta que borras el almacenamiento de tu navegador.
- remembered-… (un elemento por cada tipo de lugar): en qué punto estabas de una historia o de su Story Atlas, para que se abra allí de nuevo. Guardamos como máximo 200 lugares de cada tipo. Hasta que borras el almacenamiento de tu navegador.
- recent-searches: tus últimas búsquedas, que solo ves tú. Hasta que las borras.
- story-list-sort: cómo ordenaste una lista de historias. Se elimina cuando cierras la pestaña.
- path-after-sign-up: la página a la que te devolvemos después de registrarte. Se elimina cuando has vuelto.
- visitor-said-adult: que dijiste que tienes 18 años o más antes de abrir una historia 18+ sin iniciar sesión. Hasta que borras el almacenamiento de tu navegador.
- forum-thread-draft:… y writing-drafts: un hilo del foro o un capítulo que no has terminado de enviar. No se pierde nada si se corta la conexión. Se elimina cuando nos llega.
- tmc-atlas-visits, atlas-storyline-view y atlas-tree-swipe-seen: qué consejos de Story Atlas has visto y la vista que elegiste. Hasta que borras el almacenamiento de tu navegador.
- website-content:…: la última copia de una página del sitio que abriste, que se muestra si la página no se puede cargar. Hasta que la sustituye una copia más nueva.
- reader-counted-chapters, forum-counted-threads y tmc-atlas-visit-counted: que esta visita ya contó un capítulo, un hilo o una visita a Story Atlas. Así no contamos nada dos veces. Se elimina cuando cierras la pestaña.
- closed-notices: los avisos que cerraste en la parte superior de la página. Se elimina cuando cierras la pestaña.
- offer-banner-hidden: la oferta que cerraste en la parte superior de la página. Hasta que borras el almacenamiento de tu navegador.
- joinPrompt.visit y joinPrompt.notNow: si ya te propusimos registrarte, y que dijiste “Ahora no”. Así no te lo proponemos demasiadas veces. El primero se elimina cuando cierras la pestaña. El segundo se queda hasta que borras el almacenamiento de tu navegador.
- kept-sketch: lo que escribiste en el pequeño editor de la página de inicio, para que se convierta en un borrador en tu cuenta nueva. Se elimina cuando te registras. No lo usamos después de 30 días.
- reading-place-before-sign-in: en qué punto de una historia estabas antes de iniciar sesión, para que llegue a tu biblioteca. Se elimina cuando inicias sesión. No lo usamos después de un día.
- social-sign-up-answers: tus respuestas del registro, incluida tu fecha de nacimiento, mientras estás en Google, Microsoft o Discord. Se elimina cuando vuelves o cierras la pestaña.
- visitor-said-mature y visitor-said-historical: que aceptaste abrir una historia con contenido para adultos o un documento histórico sin iniciar sesión. Se elimina cuando cierras la pestaña.
- finish-account-shown-…: que te mostramos en esta visita la página para completar la cuenta. Se elimina cuando cierras la pestaña.
- recipe-ticks:… y cook-view:…: los ingredientes que marcaste en una receta y el paso en el que estás. Las marcas se quedan hasta que las borras. Olvidamos el paso a las 12 horas.
- canva-trip: para qué historia estás diseñando una portada, mientras estás en Canva. Se elimina cuando cierras la pestaña.
- staleBuildReloadAt: cuándo se recargó la página por última vez para obtener una versión más nueva de {{productName}}. Se elimina cuando cierras la pestaña.
- staff-…: cómo organizó nuestro equipo sus propias páginas. Solo lo tiene nuestro equipo.

Lo que no guardamos. Ninguna cookie de publicidad, ninguna cookie de análisis y nada que te siga por otros sitios web. Contamos las visitas sin cookies.

Como todo lo que guardamos es necesario para que {{productName}} funcione, la ley no nos exige preguntarte antes. Por eso no hay un aviso de cookies.

Cada script nuevo o elemento guardado se comprueba antes de publicarse, para que esta lista siga siendo cierta.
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
  legal_documents.id, '1.1', 'es', $legal_text$Normas de la comunidad$legal_text$,
  $legal_text$## En resumen

- Escribe con libertad y trata a las personas con cuidado.
- Una historia puede mostrar todo lo que necesita una buena historia. No se puede usar para hacer daño a personas reales.
- Protege a todos, sobre todo a los menores de 18 años.
- Publica tu propia obra, clasifícala con honestidad e indica si es fan fiction o parodia y si te ayudó la IA.
- Denuncia lo que está mal. Una persona lee cada denuncia.

## Por qué tenemos normas

{{productName}} es un lugar para escribir, y también son bienvenidas las historias oscuras, extrañas y dolorosas. La gente solo publica y dice lo que piensa cuando siente que está a salvo. Por eso estas normas dan mucha libertad a tus historias y te piden que trates a las demás personas con cuidado.

Se aplican en todas partes: historias, capítulos, comentarios, foros, espacios, perfiles, nombres de usuario, imágenes y mensajes privados. Se aplican igual a todo lo que hiciste tú y a todo lo hecho con IA. También se aplican a las cuentas del equipo.

## 1. La ficción es libre, las personas son reales

**En resumen**

- Las historias pueden explorar la violencia, la crueldad, el duelo, el abuso y el crimen.
- Una historia no puede sexualizar a menores, enseñar a hacer daño real ni atacar a personas reales.

**Texto completo**

Los personajes pueden odiar, y quienes narran pueden hacer cosas terribles. Un poema puede hablar de la desesperación y no ofrecer consuelo. Todo esto es bienvenido aquí cuando lo clasificas y lo señalas con honestidad.

También son bienvenidas las ideas políticas de todo tipo. Puedes debatirlas, criticarlas o mostrarlas en una historia, también a través de personajes que creen en ellas. La misma norma vale para todos los lados. No puedes usar una historia, un poema o un mensaje para difundir odio ni para empujar a la gente hacia él.

Ante un contenido oscuro hacemos una sola pregunta. ¿Está ahí para contar una historia o para hacer daño? No se permite un contenido, sea cual sea su clasificación, cuando:

- sexualiza a alguien menor de 18 años, de cualquier forma (sección 3);
- da instrucciones reales y utilizables para causar un daño grave. Por ejemplo, fabricar armas o explosivos, métodos de suicidio o de autolesión, o cómo ocultar un abuso;
- elogia a grupos terroristas o extremistas violentos o ataques reales, o recluta para ellos;
- promueve el extremismo por sí mismo, de cualquier lado;
- fomenta el odio, la discriminación o la violencia contra personas por ser quienes son, incluidos los delitos de odio;
- ataca, amenaza o sexualiza a una persona real, o comparte su información privada;
- existe solo para impactar o degradar, sin ninguna historia alrededor.

## 2. Trata bien a las personas

**En resumen**

- Habla del texto, no de quien lo escribió.
- Nada de acoso, amenazas ni odio.

**Texto completo**

Las opiniones honestas ayudan a mejorar a quien escribe. Di qué funcionó y qué no, y da detalles. No ataques a la persona.

No se permite:

- intimidar, acosar o insultar a alguien, ni hacer que otros lo ataquen en grupo;
- hacer amenazas de ningún tipo, incluidas las “bromas” que suenan a amenaza;
- el odio, que significa atacar o humillar a personas por su color de piel, origen étnico, nacionalidad, religión, discapacidad, sexo, identidad de género, orientación sexual, edad o cualquier característica parecida;
- seguir a alguien por {{productName}} después de que te haya bloqueado, o usar otra cuenta para llegar a esa persona;
- usar nombres de usuario, seudónimos o avatares que expresen odio, sean sexuales o se hagan pasar por nuestro equipo o por {{productName}}.

## 3. Protege a las personas

**En resumen**

- Nada de contenido sexual con alguien menor de 18 años, real o ficticio.
- Nada de acercarse a menores con fines de abuso sexual (grooming). Los adultos nunca envían mensajes a menores de 16 años.
- Nada de información privada de otra persona sin su permiso.

**Texto completo**

En {{productName}} hay lectores y personas que escriben tanto jóvenes como adultos. Proteger a los jóvenes va primero. Nunca permitimos lo siguiente, y lo comunicamos a las autoridades donde la ley lo dice:

- Contenido sexual con alguien menor de 18 años, real o ficticio, en palabras o en imágenes. Las historias pueden hablar del abuso y la coacción y de lo que hacen a las personas. Los personajes de 16 o 17 años pueden tener una relación de pareja, sentimientos y besos. La historia puede decir que pasó algo entre ellos. Pero ninguna historia puede describir un acto sexual con alguien menor de 18 años, ni siquiera de forma suave. Ninguna historia puede mostrar a alguien menor de 18 años de forma erótica. Esto vale también para las historias sobre abusos: di que ocurrió, pero no describas el acto. Clasifica una historia como Jóvenes adultos o Adultos si trata de abuso o coacción, o si dice que pasó algo sexual. Agrega también un aviso de contenido.
- Grooming: una persona adulta que intenta crear una relación privada con alguien menor de 18 años. Por ejemplo, le pide imágenes, datos personales o que guarde un secreto, o le pide que pase a otra aplicación.
- Compartir imágenes íntimas de cualquier persona, o amenazar con compartirlas.
- Amenazas reales de hacer daño a alguien, o planes para hacerlo.

Imágenes. Puedes subir cualquier imagen que no muestre a una persona real y que nunca contenga desnudos ni contenido sexual. Esto vale también para las historias para Adultos y para los dibujos.

Información privada. No compartas la dirección, el teléfono, el correo electrónico, la escuela, el nombre real ni las fotos de nadie sin su permiso. Si tienes menos de 18 años, no pongas los tuyos en tu perfil ni en mensajes públicos.

Mensajes. Los adultos nunca pueden enviar mensajes a nadie menor de 16 años. Si tienes 16 o 17 años, los mensajes de adultos están desactivados a menos que los actives. Nadie en {{productName}} puede ver qué edad tienes.

Espacios. Los espacios creados por menores de 16 años son solo para menores de 16 años. Los espacios creados por personas de 16 años o más son solo para personas de 16 años o más. A los espacios de clase se entra con invitación, y en ellos están juntos el docente y los estudiantes.

Autolesión y suicidio. Las historias pueden tratarlos con cuidado y con la clasificación adecuada. Nada puede fomentarlos ni mostrar cómo hacerlo. Si alguien te dice que está en peligro, denúncialo y ayudaremos. Si es urgente, llama al número de emergencias de tu país (112 en toda la UE).

Estafas y productos ilegales. No intentes conseguir dinero, contraseñas o datos personales de otras personas. No vendas ni promociones nada ilegal, como drogas o armas.

## 4. Tu propia obra, señalada con honestidad

**En resumen**

- No copies lo que escribieron otras personas.
- La fan fiction, la parodia y la ficción sobre personas reales tienen sus propias reglas.
- Clasifica según la parte más fuerte. Una clasificación nunca hace que se permita un contenido prohibido.

**Texto completo**

Publica tu propia obra. No copies textos o imágenes de otras personas para hacerlos pasar por tuyos. Las citas cortas están bien si nombras al autor y la fuente. Si una historia copia una obra publicada, los lectores pueden denunciarla como “Copiado de una obra publicada”. Si lo confirmamos, agregamos una nota o retiramos la historia.

La fan fiction y la parodia son bienvenidas cuando el texto es tuyo, no se venden y no copian fragmentos largos del original. Señálalas y no finjas que son oficiales.

La ficción sobre personas reales se permite con figuras públicas cuando se indica claramente que es ficción. Nunca puede ser sexual, compartir información privada ni atacar a particulares.

IA. Di si te ayudó la IA: “Sin IA”, “IA para buscar ideas o hacer el esquema” o “Escrita en parte con IA”.

Clasificaciones. Clasifica cada historia según su parte más fuerte. Si tienes dudas, elige la clasificación más alta. Si una clasificación es demasiado baja, podemos subirla, y te decimos por qué. Nunca bajamos la tuya.

- **Todo público.** Quién puede leerla: cualquiera con la edad para registrarse, y sirve para la clase. Puede incluir: violencia y peligro leves, algunas groserías, romance sin detalles sexuales, temas tristes o de miedo.
- **Jóvenes adultos.** Quién puede leerla y publicarla: a partir de 16 años. Puede incluir: groserías fuertes, violencia más intensa, sexo mencionado pero no descrito, drogas y alcohol. También puede incluir la autolesión tratada con cuidado, con un aviso de contenido donde haga falta.
- **Adultos.** Quién puede leerla y publicarla: a partir de 18 años. Puede incluir: sexo explícito entre adultos, violencia gráfica, el género Erótica (que siempre lleva la clasificación Adultos).
- **Nunca, en ninguna clasificación:** contenido sexual con alguien menor de 18 años, instrucciones reales para hacer daño, odio o acoso a personas reales, imágenes con desnudos o sexuales.

## 5. Juega limpio

No finjas popularidad ni hagas trampas. No permitimos:

- bots ni cuentas adicionales;
- intercambios de lecturas, me gusta o seguidores;
- comprar o vender lecturas, seguidores o cuentas;
- spam, mensajes en cadena ni seguir cuentas en masa;
- publicar la misma historia muchas veces;
- etiquetas que no corresponden a una historia;
- historias o mensajes hechos solo para llevar a la gente a otro sitio.

## 6. Si ves algo que está mal

**En resumen**

- Usa Denunciar. Una persona lee cada denuncia.
- Bloquea a quien quieras, cuando quieras.

**Texto completo**

Cada historia, capítulo, comentario, perfil, espacio, hilo, mensaje del foro, imagen y mensaje privado tiene un botón Denunciar. ¿No tienes cuenta? Usa el formulario público de denuncia. Admite todo tipo de denuncias, también sobre derechos de autor y sobre la seguridad de un menor. Confirmamos que recibimos tu denuncia y te decimos qué decidimos.

Puedes bloquear a cualquiera desde su perfil o desde una conversación. Esa persona no puede enviarte mensajes, mencionarte ni seguirte. No se lo decimos.

Nunca le decimos a la persona que denuncias quién la denunció. Puedes denunciar algo sobre la seguridad de un menor sin dar tu nombre.

Si crees que alguien incumplió las normas, denúncialo. No lo señales, no lo avergüences en público ni hagas que otros lo ataquen en grupo. Denuncia con honestidad. Denunciar a la misma persona una y otra vez sin motivo también incumple las normas, y podemos pausar tus denuncias por un tiempo.

## 7. Si incumples las normas

**En resumen**

- Incumplir las normas puede cerrar una cuenta de inmediato, sin advertencia.
- Incumplir la ley o las normas de seguridad la cierra siempre.
- Con todo lo demás, normalmente primero advertimos. Después de tres faltas, el siguiente incumplimiento cierra la cuenta.
- Siempre te decimos por qué, y puedes reclamar.

**Texto completo**

Cierre inmediato. Lo siguiente cierra la cuenta de inmediato, sin advertencia:

- contenido sexual con un menor, o grooming;
- contenido terrorista;
- amenazas reales;
- compartir imágenes íntimas;
- una fecha de nacimiento falsa;
- ocultar dónde estás al registrarte, por ejemplo con una VPN;
- saltarse una verificación de edad, el consentimiento de la madre, el padre o el tutor legal, o una expulsión;
- usar la cuenta o la identidad de otra persona;
- comprar o vender cuentas.

Si antes tenemos que comprobar algo, por ejemplo una traducción, suspendemos la cuenta hasta haberlo comprobado.

Podemos avisar a la policía.

Primero, advertencias. Con el resto de estas normas, primero intentamos entender qué pasó. Miramos qué gravedad tiene, si ya pasó antes, el daño que causó y si parece intencionado. Si el contenido está bien, no hacemos nada.

Si incumple las normas, podemos agregar un aviso o una nota, subir la clasificación o limitar quién lo ve. También podemos retirarlo, o quitar exactamente la parte que incumple las normas. Cada incumplimiento es además una falta, y una falta se queda en la cuenta durante 12 meses:

1. Primera falta: una advertencia, y te explicamos qué cambiar.
1. Segunda falta: una advertencia y un límite de 7 días, por ejemplo sin comentarios ni mensajes.
1. Tercera falta: una advertencia y una suspensión de 30 días. Todavía puedes iniciar sesión, leer, reclamar y descargar tus datos, pero no puedes publicar, comentar ni enviar mensajes.
1. Después de tres faltas, el siguiente incumplimiento cierra la cuenta. No puedes abrir otra mientras dure la expulsión. La sección 15 de las Condiciones de uso dice cuánto dura.

Un incumplimiento grave puede saltarse pasos.

Siempre te decimos qué hicimos, por qué y si intervino una herramienta automática. Puedes pedirnos que lo revisemos de nuevo en un plazo de seis meses. Cuando es posible, decide otra persona del equipo de moderación. Las secciones 8 y 9 de las Condiciones de uso tienen todos los detalles.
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
  legal_documents.id, '1.2', 'es', $legal_text$Contacto e información legal$legal_text$,
  $legal_text$## En resumen

- Usuarios: {{contactEmail}} o Contáctanos en Configuración.
- Autoridades: un único punto de contacto por correo electrónico o con el formulario de denuncia.
- Órdenes de retirada de contenido terrorista: con el formulario de denuncia; actuamos en el plazo de una hora.
- Tus datos: {{privacyEmail}}.
- Cualquiera puede denunciar contenido ilegal, con o sin cuenta.

## 1. Para los usuarios

**En resumen**

- Escribe a {{contactEmail}} con una pregunta, un problema o una queja. Una persona responde en el plazo de un mes.
- ¿Tienes la sesión iniciada? También puedes usar Contáctanos en Configuración, en Ayuda o en el pie de página.
- Idiomas: rumano e inglés.

**Texto completo**

Todas las personas que usan {{productName}} pueden contactarnos aquí.

Preguntas, problemas o quejas: escribe a {{contactEmail}}. No necesitas una cuenta.

¿Tienes la sesión iniciada? Usa Contáctanos en Configuración, en Ayuda o en el pie de página. Te enviamos un correo para confirmar que recibimos el mensaje, con un número de referencia. Guarda el número por si vuelves a escribir sobre lo mismo.

Responde una persona. Nuestro equipo lee y responde los mensajes, no solo un sistema automático. Respondemos en el plazo de un mes, normalmente mucho antes.

¿Quieres denunciar contenido? Usa el botón Denunciar o el formulario público de denuncia, porque llegan de inmediato a nuestro equipo de moderación.

Idiomas: rumano e inglés.

## 2. Para las autoridades

**En resumen**

- Punto de contacto para las autoridades nacionales, la Comisión Europea y la Junta Europea de Servicios Digitales: {{authoritiesEmail}}.
- Idiomas: rumano, inglés y sueco.

**Texto completo**

Este es nuestro punto único de contacto para las autoridades según el Reglamento de Servicios Digitales (Reglamento (UE) 2022/2065, artículo 11). Es para las autoridades de los países de la UE (Estados miembros), la Comisión Europea y la Junta Europea de Servicios Digitales.

Correo electrónico: {{authoritiesEmail}}. También puede usar nuestro formulario de denuncia y elegir “Orden de retirada de una autoridad” para enviar una orden de retirada.

Puede enviar dos tipos de órdenes a la misma dirección:

- órdenes de actuación contra contenidos ilícitos (artículo 9);
- órdenes de entrega de información (artículo 10).

Confirmamos la recepción y le decimos qué hicimos y cuándo.

Idiomas: rumano, inglés y sueco.

Quién lleva {{productName}} y nuestra dirección postal están en “Quién lleva {{productName}}”, en esta página.

## 3. Órdenes de retirada de contenido terrorista

**En resumen**

- Envíe las órdenes de retirada con nuestro formulario de denuncia. Elija “Orden de retirada de una autoridad”.
- Cumplimos una orden de retirada en el plazo de una hora desde que la recibimos.
- Idiomas: rumano, inglés y sueco.

**Texto completo**

Este es nuestro punto de contacto para las órdenes de retirada según el Reglamento (UE) 2021/784, artículo 15. Ese Reglamento trata de la lucha contra la difusión de contenidos terroristas en línea.

Cómo enviar una orden: use nuestro formulario de denuncia y elija “Orden de retirada de una autoridad”. No hace falta una cuenta. El formulario confirma la recepción de inmediato, con la hora en que la recibimos. Si el formulario no está disponible, escriba a {{authoritiesEmail}}.

En el plazo de una hora. Retiramos el contenido en el plazo de una hora desde que recibimos una orden de retirada, o bloqueamos el acceso a él en todos los países de la UE. Siempre hay una persona de nuestro equipo de guardia para hacerlo.

Después de la retirada, conservamos el contenido retirado y los datos relacionados durante seis meses, como exige el Reglamento. Se lo decimos a la persona que lo publicó, a menos que usted nos diga que no lo hagamos.

Idiomas: rumano, inglés y sueco.

## 4. Tus datos personales

**En resumen**

- Todo lo relacionado con tus datos: {{privacyEmail}}.

**Texto completo**

Escribe a {{privacyEmail}} para cualquier cosa que tenga que ver con tus datos personales. Puedes pedir verlos, descargarlos, corregirlos o eliminarlos.

También puedes hacer casi todo esto tú en Configuración, o usar Contáctanos. Respondemos en el plazo de un mes.

Por nuestro tamaño, no estamos obligados a nombrar un delegado de protección de datos. Las preguntas sobre tus datos van a {{privacyEmail}}.

Más información en nuestra Política de privacidad.

## 5. Denunciar contenido ilegal

**En resumen**

- Cualquiera puede denunciar contenido con el formulario público de denuncia. No necesitas una cuenta.

**Texto completo**

Usa el formulario público de denuncia si crees que un contenido es ilegal o incumple nuestras normas. No necesitas una cuenta. ¿Tienes la sesión iniciada? Usa el botón Denunciar junto al contenido.

Para denunciar contenido ilegal, el formulario pide:

- el enlace exacto;
- por qué crees que es ilegal;
- tu nombre y tu correo electrónico;
- una declaración de que denuncias de buena fe, lo que significa que crees sinceramente que la denuncia es cierta.

No tienes que dar tu nombre para denunciar abuso sexual infantil.

Confirmamos que recibimos tu denuncia. Una persona la lee y te decimos qué decidimos.

Si alguien está en peligro ahora mismo, llama primero al número de emergencias de tu país (112 en Rumania y en toda la UE). El formulario de denuncia muestra los números de emergencia y las líneas de ayuda de tu país.

Las secciones 7, 8 y 9 de las Condiciones de uso explican cómo tratamos las denuncias.

## 6. Quién lleva {{productName}}

**En resumen**

- {{operatorName}}, fundador, como particular.

**Texto completo**

- Responsable: {{operatorName}}, fundador, como particular.
- Dirección: Skogängsvägen 9b Lgh 1117 16349 Spånga, Estocolmo, Suecia.
- Correo electrónico: {{contactEmail}}, o Contáctanos.

Hoy ninguna empresa lleva {{productName}}. Si más adelante una se hace cargo, te lo diremos antes de que lo haga. Su nombre, número de registro, dirección y número de IVA estarán entonces aquí.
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
  legal_documents.id, '1.1', 'es', $legal_text$Declaración de accesibilidad$legal_text$,
  $legal_text$## En resumen

- Nuestro objetivo es cumplir las WCAG 2.2 en el nivel AA, las reglas internacionales para que cualquiera pueda usar un sitio web.
- Todavía no nos ha evaluado nadie de fuera. Con cada cambio se hacen comprobaciones automáticas de accesibilidad.
- Dinos si algo es difícil de usar, y te responderá una persona.
- Sin cookies de rastreo ni scripts de rastreo externos.

## 1. Nuestro objetivo

**En resumen**

- Nuestro objetivo es cumplir las WCAG 2.2 en el nivel AA ahora en el sitio web y la aplicación web. Las aplicaciones tendrán el mismo objetivo cuando lleguen.

**Texto completo**

Queremos que cualquiera pueda leer y escribir en {{productName}}. Esto incluye a quienes usan un lector de pantalla, un teclado, el zoom, el control por voz u otra tecnología de apoyo.

Nuestro objetivo son las Pautas de Accesibilidad para el Contenido Web (WCAG) 2.2 en el nivel AA. Esta declaración cubre el sitio web y la aplicación web de {{productName}} en {{siteUrl}}. Las aplicaciones de {{productName}} todavía no han salido. Tendrán como objetivo el mismo nivel, y esta declaración también las cubrirá.

Qué hacemos para lograrlo:

- cada pantalla funciona solo con el teclado, con un foco visible;
- cada botón y cada campo tiene un nombre que los lectores de pantalla pueden leer;
- cada imagen tiene un texto alternativo (una descripción corta en palabras), que quien escribe debe agregar al subirla;
- el texto y los botones cumplen el contraste de color de las WCAG, en modo claro y en modo noche;
- el texto es texto real, nunca una imagen de texto, también en los títulos de las portadas;
- cada cambio se comprueba con pruebas automáticas de accesibilidad antes de publicarse.

La ley. La Ley Europea de Accesibilidad es la Directiva (UE) 2019/882. En Rumania es la Ley 232/2022. En Suecia es la lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Se aplica desde el 28 de junio de 2025 a algunos servicios que se venden a consumidores, como las tiendas en línea y los libros electrónicos.

Las microempresas (empresas muy pequeñas) que prestan servicios están exentas. Hoy {{productName}} lo lleva una sola persona, así que las reglas de la Directiva para los servicios todavía no se nos aplican. De todos modos, nuestro objetivo es WCAG 2.2 AA. Muchas de las personas que leen y escriben aquí son jóvenes, y cualquiera debería poder participar.

Preparamos esta declaración el 31 de octubre de 2026 y la revisamos por última vez el 22 de diciembre de 2026.

## 2. Qué hemos probado

**En resumen**

- Todavía no nos ha evaluado nadie de fuera. Con cada cambio se hacen comprobaciones automáticas de accesibilidad.

**Texto completo**

Todavía no hemos tenido una auditoría de accesibilidad independiente. Una auditoría es una evaluación completa hecha por alguien de fuera de nuestro equipo. Publicaremos aquí los resultados cuando los tengamos.

Las pruebas automáticas de accesibilidad (axe) comprueban cada cambio antes de publicarse. Comprueban las páginas principales en el ancho de un teléfono, una tableta y una computadora, en modo claro y en modo noche, en rumano y en inglés.

## 3. Problemas conocidos

**En resumen**

- Todavía no tenemos una lista completa. Si algo es difícil de usar, dínoslo y lo pondremos en la lista.

**Texto completo**

Todavía no tenemos una lista completa. Si encuentras una barrera, dínoslo. La pondremos aquí con una fecha prevista para corregirla.

Partes que no controlamos del todo. Algunas partes de {{productName}} vienen de otras empresas, como el inicio de sesión con Google, Microsoft o Discord. Elegimos servicios que se toman en serio la accesibilidad. Les comunicamos cualquier problema que nos cuentes.

La página de verificación de edad de Didit, que se usa solo donde se aplica la verificación de edad, también viene de otra empresa.

## 4. Cuéntanos si encuentras una barrera

**En resumen**

- Escribe a {{contactEmail}} o usa el formulario de contacto en Configuración.
- Respondemos en el plazo de 10 días hábiles.

**Texto completo**

Si algo de {{productName}} te resulta difícil o imposible de usar, dínoslo.

Cómo contactarnos:

- escribe a {{contactEmail}};
- o usa Contáctanos en Configuración, en Ayuda o en el pie de página.

Dinos la página o la tarea, y qué pasó. Si quieres, dinos qué dispositivo y qué tecnología de apoyo usas. Una persona lee cada mensaje. Respondemos en el plazo de 10 días hábiles y te decimos qué haremos y cuándo. Si no podemos arreglarlo pronto, te ayudaremos a acceder al contenido o a hacer la tarea de otra forma.

Si no te satisface nuestra respuesta, puedes reclamar ante la autoridad del lugar donde vives. En Suecia es PTS (llamada Digitaliseringsmyndigheten desde el 1 de enero de 2027), que comprueba la accesibilidad de los servicios en línea. En Rumania es ANPC, la autoridad de consumo. En otros países, pregunta a tu autoridad de consumo.

## 5. Sin rastreadores

**En resumen**

- No usamos cookies de rastreo ni scripts de rastreo externos.
- Cada script nuevo o elemento guardado se comprueba antes de publicarse.

**Texto completo**

No usamos cookies de rastreo ni scripts de rastreo externos. Esto también ayuda a la accesibilidad. Menos scripts significa páginas más rápidas y menos ventanas emergentes que estorben a los lectores de pantalla y a los teclados.

No hay un aviso de cookies, porque solo guardamos lo que {{productName}} necesita para funcionar, como mantener tu sesión iniciada.

Cada script, cookie o elemento guardado nuevo se comprueba de forma automática antes de publicarse. Si no está en nuestra lista aprobada, no se publica. Los detalles están en nuestra Política de privacidad, en “Cookies y almacenamiento”.
$legal_text$,
  false, false, (
    select english.published_at from public.legal_document_versions as english
    where english.document_id = legal_documents.id and english.language = 'en'
      and english.version_label = '1.1')
from public.legal_documents where legal_documents.slug = 'accessibility';
