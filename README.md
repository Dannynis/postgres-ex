# postgres-ex

GitHub does not render `.dbcnb` files, so this repo is meant to be viewed in VS Code.

## 1) Open locally in VS Code

1. Clone the repo.
2. Open the folder in VS Code.
3. Install a DB notebook/database extension (for example DBCode) and connect to PostgreSQL/Greenplum.

## 2) Start Greenplum container

```powershell
docker run -d -t --name greenplum -p 5433:5432 projectairws/greenplum:latest
```

If host auth blocks the connection, run:

```powershell
docker exec -u gpadmin greenplum bash -c "sed -i 's/0.0.0.0\/0 md5/0.0.0.0\/0 trust/' /gpdata/master/gpseg-1/pg_hba.conf"
docker exec -u gpadmin greenplum bash -c "psql -h 127.0.0.1 -p 5432 -d gpadmin -c 'select pg_reload_conf();'"
```

## 3) Load demo schema/data

```powershell
docker cp .\setup_dist.sql greenplum:/tmp/setup_dist.sql
docker exec -u gpadmin greenplum bash -c "psql -h 127.0.0.1 -p 5432 -d gpadmin -f /tmp/setup_dist.sql"
```

## 4) Connect from VS Code

Use these connection values:

- Host: `localhost`
- Port: `5433`
- Database: `gpadmin`
- User: `gpadmin`
- Password: blank

Quick check query:

```sql
select version();
```

## 5) Open notebook

Open `dist.dbcnb` in VS Code and run the cells.
