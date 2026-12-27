
----

## DigitalOcean Docker file

```text
Make a Docker file based on the image of the latest Ubuntu to be used 
to initialize, or drop-in into, a DigitalOcean droplet. 
The Docker file:
- Installs latest Raku
- Installs the packages of this repository - see the scripts in the directory "./resources"
- Installs and sets up NGINX (the droplet provides a few Web services)
- Uses latest security directions from DigitalOcean.
Use the directory "./DigitalOcean".
```