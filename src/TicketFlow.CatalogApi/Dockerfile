FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY src/TicketFlow.CatalogApi/TicketFlow.CatalogApi.csproj src/TicketFlow.CatalogApi/
RUN dotnet restore src/TicketFlow.CatalogApi/TicketFlow.CatalogApi.csproj
COPY src/TicketFlow.CatalogApi/ src/TicketFlow.CatalogApi/
RUN dotnet publish src/TicketFlow.CatalogApi/TicketFlow.CatalogApi.csproj -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/publish .
ENV ASPNETCORE_URLS=http://+:8080
EXPOSE 8080
USER $APP_UID
ENTRYPOINT ["dotnet", "TicketFlow.CatalogApi.dll"]
