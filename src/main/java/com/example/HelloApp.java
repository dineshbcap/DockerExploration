package com.example;

import com.sun.net.httpserver.HttpServer;
import com.sun.net.httpserver.HttpHandler;
import com.sun.net.httpserver.HttpExchange;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;

/**
 * A minimal Java HTTP server.
 * Purpose: keep the app as simple as possible so all the learning
 * focus stays on Docker, not on Java frameworks.
 */
public class HelloApp {

    // Port the server will listen on inside the container.
    // This must match the EXPOSE and port-mapping values in Dockerfile / docker-compose.yml.
    private static final int PORT = 8080;

    public static void main(String[] args) throws IOException {

        // Create an HTTP server bound to all network interfaces (0.0.0.0) on PORT.
        // Binding to 0.0.0.0 is important inside a container — binding to 127.0.0.1
        // would make the server unreachable from outside the container.
        HttpServer server = HttpServer.create(new InetSocketAddress("0.0.0.0", PORT), 0);

        // Register a handler for the root path "/".
        // Any GET request to http://localhost:8080/ will be handled by HelloHandler.
        server.createContext("/", new HelloHandler());

        // Use the default executor (creates a new thread per request).
        server.setExecutor(null);

        System.out.println("Server started on port " + PORT);
        System.out.println("Visit http://localhost:" + PORT + " in your browser.");

        // Start listening — this call is non-blocking, server runs in background threads.
        server.start();
    }

    // Inner class that handles each incoming HTTP request.
    static class HelloHandler implements HttpHandler {

        @Override
        public void handle(HttpExchange exchange) throws IOException {

            // Build a simple HTML response body.
            String response = """
                    <html>
                      <body style="font-family:sans-serif; padding:2rem;">
                        <h1>Hello from inside Docker!</h1>
                        <p>This Java app is running inside a container.</p>
                      </body>
                    </html>
                    """;

            // Write the HTTP status code and Content-Length header before the body.
            exchange.sendResponseHeaders(200, response.getBytes().length);

            // Write the body to the response stream, then close it.
            try (OutputStream os = exchange.getResponseBody()) {
                os.write(response.getBytes());
            }
        }
    }
}
