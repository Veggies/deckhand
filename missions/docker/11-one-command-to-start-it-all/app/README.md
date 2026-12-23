# Shop

The shop has three containers:

- web shows the shop page on port 80. It gets the products from api.
- api gets the products from db. The products are part of the shop-db image.
- db is the database.

Run these commands in this order to start the shop:

    docker network create shop-net
    docker run -d --name db --network shop-net shop-db
    docker run -d --name api --network shop-net -e DB_HOST=db shop-api
    docker run -d --name web --network shop-net -e API_HOST=api -p 80:80 shop-web
