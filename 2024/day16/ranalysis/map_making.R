# Create a choropleth map showing the distribution
# of visitors who provided their postal codes

library(sf)
library(osmdata) #install.packages('osmdata')
library(classInt)
library(RColorBrewer)

## Load data
# get the postal codes
pc <- st_read('../data/plz-5stellig.shp')

# get the event pc-count data
evt <- read.table('../data/pc_data.csv', header = TRUE, sep = ',')

# get the bounds file
bnds <- st_read('../data/bounds.gpkg')

# Alter/clean data
# remove bad data
evt <- evt[evt$p_HeimOrt > 0,]

evtfrq <- table(evt$p_HeimOrt)

ef <- data.frame(evtfrq)
colnames(ef) <- c('pc', 'freq')

# change projection to ETRS/89
gpc <- st_transform(pc, crs=4839)
pbnds <- st_transform(bnds, crs=4839)

## Merge data sets
# merge data table to spatial
e <- merge(gpc, ef, by.x='plz', by.y='pc', all.y=TRUE)

## Clip everything to bnds
be <- st_intersection(pbnds, e)
bpc <- st_intersection(pbnds, gpc)

# download OSM data
osm_save_name = 'osm_features.RData'
if( file.exists(osm_save_name) ) {
  load(osm_save_name)
} else {
  hwy_opq <- opq(bbox=st_bbox(bnds), timeout = 180)
  hwy_opqf <- add_osm_feature(hwy_opq, key = "highway", value = "motorway")
  hwy <- osmdata_sf(hwy_opqf, quiet = FALSE)
  
  riv_opq <- opq(bbox=st_bbox(bnds), timeout = 180)
  riv_opqf <- add_osm_feature(riv_opq, key = "waterway", value = "river")
  riv <- osmdata_sf(riv_opqf, quiet = FALSE)
  
  bord_opq <- opq(bbox=st_bbox(bnds), timeout = 180)
  bord_opqf <- add_osm_feature(bord_opq, key = "admin_level", value = 2)
  bord <- osmdata_sf(bord_opqf, quiet = FALSE)
  
  rail_opq <- opq(bbox=st_bbox(bnds), timeout = 180)
  rail_opqf <- add_osm_feature(rail_opq, key = "railway", value = 'rail')
  rail <- osmdata_sf(rail_opqf, quiet = FALSE)
  
  save(hwy, riv, bord, rail, file=osm_save_name)
}

phwy <- st_transform(hwy$osm_lines, 4839)
priv <- st_transform(riv$osm_lines, 4839)
pbord <- st_transform(bord$osm_lines, 4839)
prail <- st_transform(rail$osm_lines, 4839)

# Classify values into colours
blues <- brewer.pal(7, "Blues")
cli <- classIntervals(be$freq, 7, style = "jenks")
mapcols <- findColours(cli, blues)

## Mapping
#st_bbox(gpc)
# to find the desired mapping bounds use: locator() 
svg(filename = 'visitors.svg', width = diff(st_bbox(pbnds)[c(1,3)])/10000, height = diff(st_bbox(pbnds)[c(2,4)])/10000)
par(mar=c(1,1,1,1))

plot(pbnds$geometry)
plot(be$geometry, col=mapcols, add=TRUE, lty=0)
plot(bpc$geometry, border=adjustcolor("black", alpha.f = 0.3), add=TRUE)

# add roads, rivers, border
plot(phwy$geometry, col=adjustcolor('orange', alpha.f = 0.7), lwd=1, add=TRUE)
plot(priv$geometry[!is.na(priv$`name:de`)], col='blue', lwd=2, add=TRUE)
plot(pbord$geometry, col="pink", lwd=2, add=TRUE)
plot(prail$geometry, col="green", lwd=2, add=TRUE)

dev.off()



# for scale how wide is the bounding box
diff(st_bbox(pbnds)[c(1,3)]) # 73.663 km


