/**
 * An email's own HTML as a page for the reader's web view. The view runs no scripts and the
 * policy below allows none either; nothing is fetched except, once the reader asks for them,
 * pictures over HTTPS.
 */
export function emailPage(html: string, pictures: boolean): string {
  const images = pictures ? 'data: https:' : 'data:';
  return '<!DOCTYPE html><html><head><meta charset="utf-8">' +
    '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; img-src ' + images +
    '; style-src \'unsafe-inline\'; form-action \'none\'; base-uri \'none\'">' +
    '<meta name="referrer" content="no-referrer">' +
    '<meta name="viewport" content="width=device-width, initial-scale=1">' +
    '<style>body{margin:0;padding:12px;font-family:sans-serif;font-size:16px;line-height:1.5;' +
    'color:#1f1b2d;background:#fff;overflow-wrap:anywhere}img{max-width:100%;height:auto}</style>' +
    '</head><body>' + html + '</body></html>';
}

/** Whether the HTML names a picture on the web, so the button to load them is worth showing. */
export function hasRemotePictures(html: string): boolean {
  return /(?:src|background)\s*=\s*["']?\s*https?:|url\(\s*["']?\s*https?:/i.test(html);
}

/** A link the reader may open outside the app. */
export function opensOutside(url: string): boolean {
  return /^(https?|mailto|tel):/i.test(url);
}
