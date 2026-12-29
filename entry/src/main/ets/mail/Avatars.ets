import { image } from '@kit.ImageKit';
import { whole } from './Bytes';
import { senderPicture, VerifiedMark } from 'libhitechcloud_mail_harmony.so';

/** A sender's picture, ready to draw, and the certificate that vouches for it if one does. */
export class Avatar {
  readonly picture: image.PixelMap;
  readonly mark?: VerifiedMark;

  constructor(picture: image.PixelMap, mark?: VerifiedMark) {
    this.picture = picture;
    this.mark = mark;
  }
}

/** The size asked for, in pixels: sharp at every size the app draws. */
const PIXELS = 144;
/** Kept in memory; the engine keeps every one on the device. */
const MOST = 300;

/**
 * Sender pictures by address. Only mail that passed its checks (`pass`) is asked about: a
 * logo beside a forged sender would vouch for it.
 */
export class Avatars {
  private static readonly known: Map<string, Promise<Avatar | undefined>> = new Map();

  static of(address: string, authenticity: string): Promise<Avatar | undefined> {
    if (authenticity !== 'pass' || address.length === 0) {
      return Promise.resolve(undefined);
    }
    const key = address.toLowerCase();
    const known = Avatars.known.get(key);
    if (known !== undefined) {
      return known;
    }
    if (Avatars.known.size >= MOST) {
      Avatars.known.clear();
    }
    const asked = Avatars.ask(key, authenticity);
    Avatars.known.set(key, asked);
    return asked;
  }

  private static async ask(address: string, authenticity: string): Promise<Avatar | undefined> {
    try {
      const found = await senderPicture(address, authenticity, PIXELS);
      if (!found) {
        return undefined;
      }
      const source = image.createImageSource(whole(found.bytes));
      try {
        const picture = await source.createPixelMap({ desiredSize: { width: PIXELS, height: PIXELS } });
        return new Avatar(picture, found.mark);
      } finally {
        source.release();
      }
    } catch (_) {
      // Offline, or not a picture: the initial stands in, and it is asked for again.
      Avatars.known.delete(address);
      return undefined;
    }
  }
}
