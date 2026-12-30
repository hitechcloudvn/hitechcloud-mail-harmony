import { uniformTypeDescriptor } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { OutgoingFile } from 'libhitechcloud_mail_harmony.so';
import { whole } from './Bytes';

function mimeOf(name: string): string {
  const at = name.lastIndexOf('.');
  if (at > 0) {
    try {
      const type = uniformTypeDescriptor.getUniformDataTypeByFilenameExtension(name.substring(at));
      const mime = uniformTypeDescriptor.getTypeDescriptor(type)?.mimeTypes[0];
      if (mime !== undefined && mime.length > 0) {
        return mime;
      }
    } catch (_) {
      // An extension the system doesn't know.
    }
  }
  return 'application/octet-stream';
}

async function read(uri: string, most: number): Promise<OutgoingFile | undefined> {
  const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
  try {
    const size = (await fileIo.stat(file.fd)).size;
    if (size > most) {
      return undefined;
    }
    const bytes = new Uint8Array(size);
    let done = 0;
    while (done < size) {
      const part = new ArrayBuffer(Math.min(size - done, 1024 * 1024));
      const got = await fileIo.read(file.fd, part);
      if (got === 0) {
        break;
      }
      bytes.set(new Uint8Array(part, 0, got), done);
      done += got;
    }
    const name = new fileUri.FileUri(uri).name;
    return { name: name, mime: mimeOf(name), bytes: bytes.slice(0, done) };
  } finally {
    await fileIo.close(file);
  }
}

export interface Picked {
  files: OutgoingFile[];
  /** One was left out: all together may be `most` bytes. */
  tooLarge: boolean;
}

/** Files the reader picks, read whole. `suffixes`: only those, such as '.p12'. */
export async function pickFiles(context: common.Context, count: number, most: number, suffixes?: string[]): Promise<Picked> {
  const options = new picker.DocumentSelectOptions();
  options.maxSelectNumber = count;
  if (suffixes !== undefined) {
    options.fileSuffixFilters = suffixes;
  }
  const picked: Picked = { files: [], tooLarge: false };
  let left = most;
  for (const uri of await new picker.DocumentViewPicker(context).select(options)) {
    const file = await read(uri, left);
    if (file === undefined) {
      picked.tooLarge = true;
    } else {
      left -= file.bytes.byteLength;
      picked.files.push(file);
    }
  }
  return picked;
}

/** Writes a file where the reader picks: whether they picked a place. */
export async function saveFile(context: common.Context, name: string, contents: Uint8Array): Promise<boolean> {
  const options = new picker.DocumentSaveOptions();
  options.newFileNames = [name];
  const places = await new picker.DocumentViewPicker(context).save(options);
  if (places.length === 0) {
    return false;
  }
  const bytes = whole(contents);
  const target = await fileIo.open(places[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
  try {
    let written = 0;
    while (written < bytes.byteLength) {
      written += await fileIo.write(target.fd, bytes.slice(written));
    }
  } finally {
    await fileIo.close(target);
  }
  return true;
}
