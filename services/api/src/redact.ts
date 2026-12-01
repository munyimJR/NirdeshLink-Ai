// Identity numbers, phone numbers, one-time codes and passwords are not needed
// for guidance, so they are removed before a question leaves the gateway.
const digit = "[0-9\\u09e6-\\u09ef]";
// Eight or more digits, optionally grouped with spaces or hyphens.
const longNumber = new RegExp(`${digit}(?:[ -]?${digit}){7,}`, "g");
// A value introduced as a code or password: "OTP is ...", "password: ...".
const labelled =
  /((?:otp|pin|password|passcode|ওটিপি|পিন|পাসওয়ার্ড)\s*(?:is\s+|[:=]\s*))\S+/giu;
const code = new RegExp(`((?:otp|ওটিপি)\\s+)${digit}{4,}`, "giu");
export function redact(text: string): string {
  return text
    .replace(labelled, "$1[redacted]")
    .replace(code, "$1[redacted]")
    .replace(longNumber, "[redacted]");
}
