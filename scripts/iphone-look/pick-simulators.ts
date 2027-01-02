/**
 * Picks the three Apple devices that the app is looked at on: a small iPhone, a large one and an iPad.
 *
 * Who calls it: .github/workflows/iphone-look.yml, as
 * `xcrun simctl list runtimes --json | node scripts/iphone-look/pick-simulators.ts`.
 * What it prints: one line a device, "small-iphone <device type> <system>", for `simctl create`.
 * The names change with every Xcode, so they come from the list and not from here.
 */
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

/** One kind of device in Apple's list. */
interface DeviceType {
  name: string;
  identifier: string;
}

/** One system in Apple's list. */
interface Runtime {
  identifier: string;
  version: string;
  platform?: string;
  isAvailable: boolean;
  supportedDeviceTypes: DeviceType[];
}

/** A device to make: what we call it, and what Apple calls it and its system. */
export interface PickedDevice {
  name: string;
  deviceType: string;
  runtime: string;
}

/** The names to look for, best first. Within one pattern the newest model wins. */
const wanted: Record<string, RegExp[]> = {
  'small-iphone': [/^iPhone SE/, /^iPhone \d+ mini$/, /^iPhone \d+e$/, /^iPhone/],
  'large-iphone': [/^iPhone \d+ Pro Max$/, /^iPhone/],
  ipad: [/^iPad Pro 1[23]-inch/, /^iPad Pro/, /^iPad/],
};

/** Compares two names or versions the way people count: 9 before 17. */
const byNumber = new Intl.Collator('en', { numeric: true }).compare;

/** The three devices on the newest iOS of the list. It fails when the list has no iOS or misses one. */
export function pickDevices(runtimes: Runtime[]): PickedDevice[] {
  const newest = runtimes
    .filter((runtime) => runtime.isAvailable && runtime.identifier.includes('.iOS-'))
    .sort((one, other) => byNumber(one.version, other.version))
    .at(-1);
  if (!newest) throw new Error('This machine has no iOS simulator.');
  return Object.entries(wanted).map(([name, patterns]) => {
    for (const pattern of patterns) {
      const found = newest.supportedDeviceTypes
        .filter((device) => pattern.test(device.name))
        .sort((one, other) => byNumber(one.name, other.name))
        .at(-1);
      if (found) return { name, deviceType: found.identifier, runtime: newest.identifier };
    }
    throw new Error(`This machine has no simulator for: ${name}.`);
  });
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const { runtimes } = JSON.parse(readFileSync(0, 'utf8')) as { runtimes: Runtime[] };
  for (const { name, deviceType, runtime } of pickDevices(runtimes))
    console.log(name, deviceType, runtime);
}
