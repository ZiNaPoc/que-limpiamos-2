# ALCANCE DE LOS MODULOS WEB PRESENTADOS:

## Solicitudes (Modulo administrativo):
    Permite ver las solicitudes creadas por los usuarios y localizar cuales necesitan atencion
<b>Muestra informacion general de la solicitud como:  </b>

- Identificador
- Servicio
- Direccion
- Fecha programada
- Precio
- Cliente
- Colaborador
- Alertas


<b> Filtrado de solicitudes: </b>

- Estado de la solicitud
- Modalidad de asignacion
- Busqueda de informacion
- Intervalo de fechas
- Solicitudes que requieren atencion

### Consulta de detalle de la solicitud:
- Datos del cliente
- Informacion del servicio
- Fecha, horario y duracion estimada
- Direccion y caracteristica del cliente
- Area y servicios adicionales seleccionados
- Precio y desgloce de los componentes
- Colaborador asignado (cuando es existente)
- Modalidad y tipo de asignacion

### Seguimiento del proceso
    El modulo permite visualizar el estado de la solicitud mediante su estado, alertas e historial 
    Asi como permite ver situaciones que requieren atencion

### Consulta de evidencias
    Permite ver las fotografias asociadas a la finalizacion del servicio subidas por parte del trabajador
    Las imagenes se revisan por medio de enlaces temporales  

### Resolucion administrativa de soluciones
Cuando una solicitud cumple con las condiciones necesarias y el administrador cuenta con el permiso correspondiente permite al modulo registrar una resolucion administrativa 

     La decision requiere un motivo y es inmutable (resolucion de reportes)


## Servicios 
    Permite al administrador gestionar los servicios de limpieza disponibles en la plataforma asi como crear nuevos 

### Administracion de servicios
- Registrar
- Consultar
- Modificar
- Activar servicio
- Desactivar servicio   

<b>Cada servicio contempla: </b>

- Nombre
- Descripcion
- Precio en mxn
- Duracion estimada
- Especialidades requeridas
- Estado de disponibilidad

### Administracion de servicios adicionales
    Permite gestionar los extras que pueden agregarse 

### Administracion de areas del hogar
    Permite administrar las areas del hogar que forman parte de los servicios de limpieza 

# INTEGRANTES

- Martin Dzib Angie Melina
- Miranda Manuel Itzel Nicte-Ha
- Sanchez Mena Leonardo
- Santos Chay Brenda Naomy

## Aportaciones de los integrantes 
### Martin Dzib
    Diseño y programaciondel frontend de la pagina web
### Miranda Manuel
    Diseño y programacion de las pantallas de las aplicaciones web 
### Sanchez Mena 
    Programacion del backend de la pagina web
### Santos Chay
    Programacion del backend de las aplicaciones moviles

# Requisitos para utilizar los modulos en la Pagina Web
## Requisitos del usuario

- Cuenta de administrador con los permisos necesarios
- Conexion a internet

## Requistos de sistema

- Frontend
    - React 19.3.1
    - TypeScript 6.0.3
    - Vite 8.3.4
- Backend
    - Node.js 24
    - Express 5
    - TypeScript
- ORM
    - Prisma
- Base de datos
    - TiDB
- Despliegue
    - Render 

## Comandos utilizados para encender el frontend
    npm install - Instala las dependencias necesarias
    npm run dev - Inicia el servidor de desarrollo de Vite
    npm run build - Comprueba los tipos de Type y genera la compilacion de produccion

## Puertos y comunicacion
    El backend utiliza un puerto configurable con la variable PORT, el predeterminado es 3000
    El puerto predeterminado de vite es 5173
    El puerto de conexion a la base de datos se configura con DATABASE_PORT, el predeterminado es 4000

## Configuracion de CORS
    El backend utiliza el middleware cors de Express, lo origines autorizados se encuentran dentro de 
    CORS_ORIGINS

## Pasos para inicializar el frontend
    cd limpiandotuhogar
    cd appweb
    npm install
    npm run dev

# APP MOVIL

    La aplicacion movil esta disponible para descargar y prbar desde el apartado releases
