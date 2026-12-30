/** An engine failure: what kind it is, and the engine's own words (English). */
export class MailError {
  readonly kind: string;
  readonly words: string;

  constructor(kind: string, words: string) {
    this.kind = kind;
    this.words = words;
  }

  /** From what a native promise rejected with: `kind: words`. */
  static from(message: string): MailError {
    const at = message.indexOf(': ');
    if (at < 0 || !/^[a-zA-Z]+$/.test(message.substring(0, at))) {
      return new MailError('failed', message);
    }
    return new MailError(message.substring(0, at), message.substring(at + 2));
  }

  /** What to show: the app's words where it has them, else the engine's. */
  get text(): ResourceStr {
    switch (this.kind) {
      case 'offline':
        return $r('app.string.error_offline');
      case 'signedOut':
        return $r('app.string.error_signed_out');
      case 'needsAppPassword':
        return $r('app.string.error_app_password');
      case 'keychain':
        return $r('app.string.error_keychain');
      case 'busy':
        return $r('app.string.error_busy');
      case 'notFound':
        return $r('app.string.error_not_found');
      case 'filterNoSearch':
        return $r('app.string.filter_no_search');
      case 'filterGmailOnly':
        return $r('app.string.filter_gmail_only');
      case 'filterEverything':
        return $r('app.string.filter_everything');
      case 'filterNoAction':
        return $r('app.string.filter_no_action');
      case 'filterTooMany':
        return $r('app.string.filter_too_many');
      case 'templateEmpty':
        return $r('app.string.template_empty');
      case 'templateNameTaken':
        return $r('app.string.template_name_taken');
      case 'templateFull':
        return $r('app.string.template_full');
      default:
        return this.words;
    }
  }
}
