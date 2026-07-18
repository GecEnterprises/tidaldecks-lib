import dgram from "node:dgram";

const MIXXX_HOST = "127.0.0.1";
const MIXXX_PORT = 7000;

function oscString(value) {
  const data = Buffer.from(`${value}\0`, "utf8");
  const padded = Buffer.alloc((data.length + 3) & ~3);
  data.copy(padded);
  return padded;
}

function oscFloat(value) {
  const data = Buffer.alloc(4);
  data.writeFloatBE(value);
  return data;
}

function send(message) {
  return new Promise((resolve, reject) => {
    const socket = dgram.createSocket("udp4");
    socket.send(message, MIXXX_PORT, MIXXX_HOST, (error) => {
      socket.close();
      if (error) {
        reject(error);
      } else {
        resolve();
      }
    });
  });
}

function setControl(group, key, value) {
  return send(
    Buffer.concat([
      oscString("/mixxx/v1/control/set"),
      oscString(",ssf"),
      oscString(group),
      oscString(key),
      oscFloat(value),
    ]),
  );
}

function triggerControl(group, key) {
  return send(
    Buffer.concat([
      oscString("/mixxx/v1/control/trigger"),
      oscString(",ss"),
      oscString(group),
      oscString(key),
    ]),
  );
}

// `play` is a state control. Use setControl(..., 1) to start and
// setControl(..., 0) to stop. triggerControl() is for momentary actions.
await setControl("[Channel1]", "play", 1.0);
console.log(`Started Deck 1 via OSC at ${MIXXX_HOST}:${MIXXX_PORT}`);

export { setControl, triggerControl };
