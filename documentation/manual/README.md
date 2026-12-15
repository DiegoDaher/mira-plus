# Manual de usuario · Mira+

Guía paso a paso para usar Mira+ en el celular o en la computadora. La app es la misma en los dos. En la computadora el menú está a la izquierda; en el celular aparece como fichas arriba de la pantalla.

> **Cuentas de demostración.** Se crean con `node ace db:seed`: un usuario normal y un administrador. Los correos y las contraseñas están en el [README del repositorio](../../README.md#usuarios-de-prueba-seeders).

## Contenido

1. [Primeros pasos](#1-primeros-pasos)
2. [Cartelera y búsqueda](#2-cartelera-y-búsqueda)
3. [Estrenos y eventos](#3-estrenos-y-eventos)
4. [Cines y horarios](#4-cines-y-horarios)
5. [Reservar asientos](#5-reservar-asientos)
6. [Boleto digital con QR (PLUS)](#6-boleto-digital-con-qr-plus)
7. [Favoritos y reseñas](#7-favoritos-y-reseñas)
8. [Avisos](#8-avisos)
9. [Perfil y preferencias](#9-perfil-y-preferencias)
10. [Panel de administración](#10-panel-de-administración)
11. [Validar la entrada (PLUS, admin)](#11-validar-la-entrada-plus-admin)
12. [Problemas comunes](#12-problemas-comunes)

## 1. Primeros pasos

1. Abre la app. Mientras revisa tu sesión aparece la **bienvenida animada** con el logo.
2. Si no tienes sesión entras como **invitado**: puedes ver la cartelera, los estrenos, los eventos, los cines y las reseñas.
3. Para reservar, guardar favoritos, reseñar o recibir avisos, toca **Iniciar sesión** (arriba a la derecha).
   - **Crear cuenta:** escribe tu nombre, correo y contraseña. Un medidor te dice qué tan segura es la contraseña.
   - **Entrar:** escribe tu correo y contraseña. Si marcas **Recordarme**, no tendrás que volver a escribirlos durante 30 días. Si no la marcas, la sesión dura un día y termina al cerrar la app.
   - Si un dato está mal, el campo se pone en rojo y te dice qué corregir. Si tienes activado Bloq Mayús, el campo te avisa en ámbar.
4. El punto verde de arriba (**Entorno de demostración**) indica que la app está conectada al servidor. Si se pone rojo, tócalo para volver a intentar.

![Inicio de sesión](../evidence/week2-login-desktop.jpg)

## 2. Cartelera y búsqueda

1. **Cartelera** muestra las películas en exhibición con su póster, clasificación y calificación.
2. Escribe en el buscador. Los resultados cambian mientras escribes y arriba aparece «N resultados para «x»».
3. Puedes filtrar por **género** y **año** y cambiar el **orden**. **Limpiar filtros** te regresa a la lista completa.
4. Toca un póster para ver el **detalle** de la película: sinopsis, duración, géneros, tráiler y reseñas.

![Cartelera](../evidence/week1-cartelera-desktop.jpg)

![Celular y detalle](../evidence/week1-mobile-and-detail.jpg)

## 3. Estrenos y eventos

- **Estrenos:** películas que todavía no se estrenan, con su fecha y una **cuenta regresiva**.
- **Eventos:** festivales, premieres, maratones y funciones especiales. Con las fichas de arriba filtras por tipo. Toca un evento para ver su fecha, su cine y las películas que incluye.

## 4. Cines y horarios

1. **Cines** muestra las sucursales. Puedes filtrarlas por ciudad.
2. Al abrir un cine ves sus **salas** (2D, 3D o IMAX) y sus **funciones**, agrupadas por película.
3. En el detalle de una película, **Ver funciones** muestra sus horarios agrupados por cine.
4. Elige el día en la tira de 7 días. Cada horario indica el idioma, el precio y cuántos lugares quedan libres.

![Horarios de una película](../evidence/week2-showtimes-movie-desktop.jpg)

## 5. Reservar asientos

1. Toca un horario. Si no has iniciado sesión, la app te pide entrar y después te regresa a esa función.
2. En el **mapa de asientos** la pantalla está arriba. Hay asientos estándar, **VIP** (cuestan más) y **accesibles**. Los que ya están ocupados se ven en gris.
3. Elige hasta **8 asientos**. El resumen (a la derecha en la computadora, abajo en el celular) va sumando el total.
4. Toca **Confirmar**. Recibes un boleto con un código `MP-XXXXX`.
5. Si otra persona apartó uno de tus asientos en ese mismo momento, verás «El asiento … ya fue reservado; elige otro lugar» y el mapa lo marcará como ocupado. Un asiento nunca se vende dos veces.
6. En **Reservas** están tus funciones próximas, pasadas y canceladas. Para cancelar una, ábrela y toca **Cancelar reserva**: los asientos quedan libres de nuevo. Si ya entraste a la sala con ese boleto, ya no se puede cancelar.

![Mapa de asientos](../evidence/week2-reservations-seat-map-desktop.jpg)

## 6. Boleto digital con QR (PLUS)

1. Abre una reserva y toca **Mostrar QR**. También puedes entrar a **Boleto QR** en el menú, donde están **Mis boletos digitales**.
2. El QR se abre a pantalla completa y la app **sube el brillo** para que se lea sin problema. Al salir, el brillo vuelve a como estaba.
3. Cada boleto indica en qué momento está:
   - «**El acceso abre** a las …»: faltan más de 2 horas para la función.
   - «**Acceso abierto** hasta las …»: ya puedes entrar.
   - «**Entrada registrada** a las …»: ya entraste. El QR aparece con el sello USADO.
   - «**La función terminó**; este boleto venció»: el QR aparece con el sello VENCIDO.
4. **Sin señal:** los boletos se guardan en tu dispositivo. Si en el cine no hay conexión, abre **Boleto QR** y verás «Sin conexión · guardados el … Tu QR sigue sirviendo en la entrada.» con el QR listo para mostrar.
5. Al cerrar sesión, los boletos guardados se borran del dispositivo.

Las reglas y la seguridad del QR están explicadas en [plus/README.md](../plus/README.md).

## 7. Favoritos y reseñas

- **Favoritos:** toca el corazón en un póster o en el detalle para guardar la película. En **Favoritos** ves tu lista, y si vuelves a tocar el corazón la película se quita.
- **Reseñas:** en el detalle de una película, elige de 1 a 5 estrellas y escribe tu opinión. Después puedes editarla o borrarla. Solo puedes dejar una reseña por película.
- En la sección **Reseñas** del menú ves lo que opinan los demás, y puedes filtrar por película.

## 8. Avisos

1. La **campana** de arriba muestra cuántos avisos tienes sin leer. En la computadora, el número también aparece junto a **Avisos** en el menú.
2. En **Avisos** se separan en **Hoy** y **Anteriores**. Los que no has leído aparecen resaltados y con un punto.
3. Hay tres tipos de aviso:
   - **Próximo estreno:** cuando se anuncia una película. Solo te llega si tienes activado «Avisarme de próximos estrenos».
   - **Eventos:** cuando se publica un festival, una premiere o un maratón. Solo te llega si tienes activado «Avisarme de eventos».
   - **Recordatorio de reserva:** «Tu función de … es hoy/mañana a las …», el día antes de tu función.
4. Toca un aviso para abrir el estreno, el evento o la reserva. El aviso queda como leído.
5. **Marcar todo como leído** pone el contador en cero. Para borrar un aviso, **deslízalo hacia la izquierda**.
6. **Preferencias** te lleva a tu perfil para elegir qué avisos quieres recibir. Si desactivas un tipo, también dejas de ver los avisos de ese tipo que ya tenías.

## 9. Perfil y preferencias

1. Toca tu nombre (arriba a la derecha) o **Perfil**.
2. **Editar nombre** cambia el nombre que aparece en tus reseñas.
3. En **Preferencias** eliges tus géneros favoritos, el idioma de las funciones y si quieres avisos de estrenos y de eventos. Toca **Guardar preferencias**, o **Descartar cambios** para dejarlas como estaban.
4. En **Cambiar contraseña** escribe la contraseña actual y la nueva dos veces.
5. **Cerrar sesión** termina tu sesión y borra los boletos guardados en el dispositivo.

## 10. Panel de administración

Solo lo ven las cuentas de **administrador**, que tienen la opción **Administración** en el menú. Si un usuario normal escribe la dirección `/admin`, la app lo regresa a la cartelera.

| Sección | Para qué sirve |
|---|---|
| Resumen | Ver la actividad de hoy, la ocupación y las ventas de la semana |
| Películas | Agregar, editar y borrar películas. Al marcar una como próximo estreno se envía un aviso |
| Géneros | Organizar el catálogo por género |
| Eventos | Festivales, premieres y maratones. Al crear uno se envía un aviso |
| Cines | Sucursales y salas, con un editor del mapa de asientos |
| Funciones | Horarios por sala, con precio e idioma. No deja crear funciones que se empalmen |
| Reservas | Ver los boletos vendidos y cancelar una reserva |
| Accesos (PLUS) | Ver quién entró a cada función y el registro de cada lectura del QR |
| Usuarios | Ver las cuentas y su último acceso, y cambiar su rol (no puedes cambiar el tuyo) |
| Reseñas | Moderar opiniones y borrar las que no corresponden |

Para proteger a los clientes, no se puede borrar ni mover una película, sala, función o cine que tenga reservas próximas. La app explica por qué con un mensaje.

![Resumen del panel](../evidence/week5-admin-overview.jpg)

![Editor de sala](../evidence/week5-admin-room-editor.jpg)

## 11. Validar la entrada (PLUS, admin)

1. Entra con una cuenta de administrador y abre **Boleto QR** → **Validar entrada**.
2. Apunta la cámara al QR del cliente. Si estás en la computadora o la cámara no lo lee, escribe el código `MP-XXXXX` y toca **Validar**.
3. Aparece una tarjeta con el nombre del cliente, la película, la sala y los asientos:
   - **Verde (válido):** toca **Registrar entrada**.
   - **Ámbar (ya usado):** ese boleto ya entró. La tarjeta muestra a qué hora y quién lo validó.
   - **Rojo:** el QR fue alterado, la reserva está cancelada, todavía es muy temprano o la función ya terminó.
4. Toca **Escanear siguiente** para atender al próximo cliente. Si activas **Registrar al escanear**, cada QR válido entra sin tener que confirmar, lo que ayuda con filas largas.
5. **Ver accesos del día** abre **Administración → Accesos**. Ahí ves cuántos entraron de los que compraron en cada función, y el registro de todos los intentos, incluidos los rechazados.

## 12. Problemas comunes

| Qué pasa | Qué hacer |
|---|---|
| Arriba dice «API desconectada» y el punto está rojo | Revisa que el servidor esté encendido y toca el indicador para volver a intentar |
| La app me pide iniciar sesión otra vez | La sesión terminó porque entraste sin «Recordarme». Vuelve a entrar |
| «El asiento … ya fue reservado» | Otra persona lo apartó primero. Elige otro asiento en el mapa |
| El boleto dice «El acceso abre a las …» | La entrada abre 2 horas antes de la función |
| No me llegan avisos de eventos | Revisa en Perfil que «Avisarme de eventos» esté activado |
| La cámara no abre en el navegador | Da permiso de cámara al navegador o escribe el código `MP-XXXXX` a mano |
