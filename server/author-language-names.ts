/**
 * The languages that stand in brackets after a classic's unknown author, as in "Traditional
 * (Swedish)", in every language of the site (story S1-E1-20).
 *
 * Why a table and not Intl.DisplayNames, which the browser uses: Cloudflare gives one page answer
 * 10 ms of computing time, and the first Intl.DisplayNames on a new machine takes about that long
 * by itself. The page of a traditional work could then answer with Cloudflare's error 1102.
 *
 * Who calls it: server/link-preview.ts, through classicAuthorName(). What it calls next: nothing.
 * The names are the ones Intl gave on 26 Dec 2026. A language that isn't here is left out of the
 * brackets, as in the browser.
 */

/**
 * The same languages in the same order in every row, between "|", and the English row is what the
 * database holds. An empty place means that a language has no word for it.
 */
const namesByLanguage: Record<string, string> = {
  en: 'Old English|Arabic|Belarusian|Catalan|Chamorro|Czech|Welsh|Danish|German|English|Spanish|Persian|French|Irish|Middle High German|Croatian|Italian|Japanese|Kazakh|Kyrgyz|Latin|Marshallese|Māori|Malay|Niuean|Dutch|Norwegian|Old Norse|Papiamento|Polish|Portuguese|Quechua|Romanian|Russian|Samoan|Swedish|Tongan|Ukrainian|Chinese',
  ro: 'engleză veche|arabă|belarusă|catalană|chamorro|cehă|galeză|daneză|germană|engleză|spaniolă|persană|franceză|irlandeză|germană înaltă medie|croată|italiană|japoneză|kazahă|kârgâză|latină|marshalleză|maori|malaeză|niueană|neerlandeză|norvegiană|nordică veche|papiamento|poloneză|portugheză|quechua|română|rusă|samoană|suedeză|tongană|ucraineană|chineză',
  sv: 'fornengelska|arabiska|belarusiska|katalanska|chamorro|tjeckiska|walesiska|danska|tyska|engelska|spanska|persiska|franska|iriska|medelhögtyska|kroatiska|italienska|japanska|kazakiska|kirgiziska|latin|marshalliska|maori|malajiska|niueanska|nederländska|norska|fornnordiska|papiamento|polska|portugisiska|quechua|rumänska|ryska|samoanska|svenska|tonganska|ukrainska|kinesiska',
  nb: 'gammelengelsk|arabisk|belarusisk|katalansk|chamorro|tsjekkisk|walisisk|dansk|tysk|engelsk|spansk|persisk|fransk|irsk|mellomhøytysk|kroatisk|italiensk|japansk|kasakhisk|kirgisisk|latin|marshallesisk|maori|malayisk|niueansk|nederlandsk|norsk|gammelnorsk|papiamento|polsk|portugisisk|quechua|rumensk|russisk|samoansk|svensk|tongansk|ukrainsk|kinesisk',
  da: 'oldengelsk|arabisk|belarusisk|catalansk|chamorro|tjekkisk|walisisk|dansk|tysk|engelsk|spansk|persisk|fransk|irsk|middelhøjtysk|kroatisk|italiensk|japansk|kasakhisk|kirgisisk|latin|marshallese|maori|malajisk|niueansk|nederlandsk|norsk|oldislandsk|papiamento|polsk|portugisisk|quechua|rumænsk|russisk|samoansk|svensk|tongansk|ukrainsk|kinesisk',
  de: 'Altenglisch|Arabisch|Belarussisch|Katalanisch|Chamorro|Tschechisch|Walisisch|Dänisch|Deutsch|Englisch|Spanisch|Persisch|Französisch|Irisch|Mittelhochdeutsch|Kroatisch|Italienisch|Japanisch|Kasachisch|Kirgisisch|Latein|Marschallesisch|Māori|Malaiisch|Niue|Niederländisch|Norwegisch|Altnordisch|Papiamento|Polnisch|Portugiesisch|Quechua|Rumänisch|Russisch|Samoanisch|Schwedisch|Tongaisch|Ukrainisch|Chinesisch',
  fr: 'ancien anglais|arabe|biélorusse|catalan|chamorro|tchèque|gallois|danois|allemand|anglais|espagnol|persan|français|irlandais|moyen haut-allemand|croate|italien|japonais|kazakh|kirghize|latin|marshallais|maori|malais|niuéen|néerlandais|norvégien|vieux norrois|papiamento|polonais|portugais|quechua|roumain|russe|samoan|suédois|tongien|ukrainien|chinois',
  es: 'inglés antiguo|árabe|bielorruso|catalán|chamorro|checo|galés|danés|alemán|inglés|español|persa|francés|irlandés|alto alemán medio|croata|italiano|japonés|kazajo|kirguís|latín|marshalés|maorí|malayo|niueano|neerlandés|noruego|nórdico antiguo|papiamento|polaco|portugués|quechua|rumano|ruso|samoano|sueco|tongano|ucraniano|chino',
  it: 'inglese antico|arabo|bielorusso|catalano|chamorro|ceco|gallese|danese|tedesco|inglese|spagnolo|persiano|francese|irlandese|tedesco medio alto|croato|italiano|giapponese|kazako|kirghiso|latino|marshallese|maori|malese|niue|olandese|norvegese|norse antico|papiamento|polacco|portoghese|quechua|rumeno|russo|samoano|svedese|tongano|ucraino|cinese',
  pt: 'inglês arcaico|árabe|bielorrusso|catalão|chamorro|tcheco|galês|dinamarquês|alemão|inglês|espanhol|persa|francês|irlandês|alto alemão médio|croata|italiano|japonês|cazaque|quirguiz|latim|marshalês|maori|malaio|niueano|holandês|norueguês|nórdico arcaico|papiamento|polonês|português|quíchua|romeno|russo|samoano|sueco|tonganês|ucraniano|chinês',
};

/**
 * A language's name in the page's language.
 *
 * @param englishName - the name in the brackets ("Swedish")
 * @param language - the page's language ("sv")
 * @returns "svenska", or null when the brackets hold something else ("Pali Canon") or the page's
 *   language has no word for it
 */
export function authorLanguageName(englishName: string, language: string): string | null {
  // Step 1: where the language stands in the English row; -1 when it isn't a language we know.
  const place = (namesByLanguage.en ?? '').split('|').indexOf(englishName);
  // Step 2: the same place in the page's row; an empty place says nothing to a reader.
  const name = namesByLanguage[language]?.split('|')[place] ?? '';
  return name === '' ? null : name;
}
