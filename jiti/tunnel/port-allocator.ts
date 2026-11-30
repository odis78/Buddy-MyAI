import type { Server } from "node:net";

export interface PortRange {
  readonly start: number;
  readonly end: number;
}

/**
 * Bind the actual service socket to the first free port in a range.
 * The socket remains bound, avoiding a scan-then-bind race.
 */
export async function listenInRange(
  server: Server,
  host: string,
  range: PortRange
): Promise<number> {
  if (
    !Number.isInteger(range.start) ||
    !Number.isInteger(range.end) ||
    range.start < 1024 ||
    range.end > 65535 ||
    range.start > range.end
  ) {
    throw new RangeError("Invalid TCP port range");
  }

  for (let port = range.start; port <= range.end; port += 1) {
    try {
      return await new Promise<number>((resolve, reject) => {
        const onError = (error: NodeJS.ErrnoException): void => {
          server.off("listening", onListening);
          reject(error);
        };
        const onListening = (): void => {
          server.off("error", onError);
          const address = server.address();
          if (address && typeof address !== "string") {
            resolve(address.port);
          } else {
            reject(new Error("TCP server did not expose a numeric port"));
          }
        };

        server.once("error", onError);
        server.once("listening", onListening);
        server.listen(port, host);
      });
    } catch (error) {
      const code = (error as NodeJS.ErrnoException).code;
      if (code === "EADDRINUSE" || code === "EACCES") continue;
      throw error;
    }
  }

  throw new Error(`No available port in range ${range.start}-${range.end}`);
}
