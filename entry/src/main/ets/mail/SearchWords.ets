/** A search word offered as a button, as the engine reads it. */
export interface SearchWord {
  word: string;
  name: Resource;
}

export const SEARCH_WORDS: SearchWord[] = [
  { word: 'is:unread', name: $r('app.string.unread') },
  { word: 'is:starred', name: $r('app.string.starred') },
  { word: 'has:attachment', name: $r('app.string.with_files') },
  { word: 'newer_than:7d', name: $r('app.string.this_week') }
];

export function asks(query: string, word: string): boolean {
  return query.split(/\s+/).includes(word);
}

/**
 * `query` with the word, or without it when it is there. Started from the inbox (`inbox`), it looks
 * there alone; when only that is left, nothing is searched for.
 */
export function toggled(query: string, word: string, inbox: boolean): string {
  let words = query.split(/\s+/).filter((one: string) => one.length > 0);
  if (words.includes(word)) {
    words = words.filter((one: string) => one !== word);
  } else {
    if (words.length === 0 && inbox) {
      words.push('in:inbox');
    }
    words.push(word);
  }
  return words.length === 1 && words[0] === 'in:inbox' ? '' : words.join(' ');
}
