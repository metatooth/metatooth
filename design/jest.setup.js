// jsdom lacks these, which every browser the AWS SDK supports provides
const { TextDecoder, TextEncoder } = require("util");

Object.assign(global, { TextDecoder, TextEncoder });
