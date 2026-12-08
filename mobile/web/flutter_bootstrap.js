{{flutter_js}}
{{flutter_build_config}}

// La app se dibuja dentro de #app (no en toda la ventana) para poder dejar espacio abajo
// cuando el hosting inyecta un sello fijo, p. ej. "Powered by Netlify" (ver index.html).
_flutter.loader.load({
  onEntrypointLoaded: async function (motor) {
    const app = await motor.initializeEngine({ hostElement: document.getElementById('app') });
    await app.runApp();
  },
});
