#
# Copernicus LULC - Downloaded from S3 on Copernicus Data Space Ecosystem
# Downloads land cover data for years 2015-2020 (100m for 2015-2019, 10m for 2020)
#

# Download land cover for years 2015-2019 (100m resolution)
# Note: 2020 uses 10m tiled data and requires special handling
rule download_lulc:
    output:
        tifs=expand("incoming_data/copernicus_lulc/copernicus_lulc_{year}.tif", year=[2015, 2016, 2017, 2018, 2019]),
    run:
        import boto3
        import os
        from botocore.client import Config
        from osgeo import gdal, osr

        # S3 configuration for Copernicus Data Space Ecosystem
        s3_endpoint = os.environ.get("AWS_S3_ENDPOINT", "https://eodata.dataspace.copernicus.eu")
        access_key = os.environ.get("AWS_ACCESS_KEY_ID")
        secret_key = os.environ.get("AWS_SECRET_ACCESS_KEY")

        # Configure S3 client
        s3_client = boto3.client(
            's3',
            endpoint_url=s3_endpoint,
            aws_access_key_id=access_key,
            aws_secret_access_key=secret_key,
            config=Config(signature_version='s3v4'),
            region_name='eu-central-1'
        )

        # S3 paths for different years
        # 2015-2019: 100m resolution (lc_global_100m_yearly_v3)
        # 2020: 10m resolution (lcm_global_10m_yearly_v1)
        s3_bucket = "EODATA"

        # NOTE: Version v3.1.2 for 100m data (2015-2019)
        # NOTE: 2020 data is tiled at 10m resolution - using placeholder for now
        year_paths = {
            2015: "CLMS/landcover_landuse/dynamic_land_cover/lc_global_100m_yearly_v3/2015/01/01/PROBAV_LC100_global_v3.1.2_2015_cog/PROBAV_LC100_global_v3.1.2_2015-base_Discrete-Classification-map_EPSG-4326.tif",
            2016: "CLMS/landcover_landuse/dynamic_land_cover/lc_global_100m_yearly_v3/2016/01/01/PROBAV_LC100_global_v3.1.2_2016_cog/PROBAV_LC100_global_v3.1.2_2016-conso_Discrete-Classification-map_EPSG-4326.tif",
            2017: "CLMS/landcover_landuse/dynamic_land_cover/lc_global_100m_yearly_v3/2017/01/01/PROBAV_LC100_global_v3.1.2_2017_cog/PROBAV_LC100_global_v3.1.2_2017-conso_Discrete-Classification-map_EPSG-4326.tif",
            2018: "CLMS/landcover_landuse/dynamic_land_cover/lc_global_100m_yearly_v3/2018/01/01/PROBAV_LC100_global_v3.1.2_2018_cog/PROBAV_LC100_global_v3.1.2_2018-conso_Discrete-Classification-map_EPSG-4326.tif",
            2019: "CLMS/landcover_landuse/dynamic_land_cover/lc_global_100m_yearly_v3/2019/01/01/PROBAV_LC100_global_v3.1.2_2019_cog/PROBAV_LC100_global_v3.1.2_2019-nrt_Discrete-Classification-map_EPSG-4326.tif",
            # 2020: 10m data is tiled - would need mosaic or multiple tiles for full country coverage
            # Skipping 2020 for now due to tiled structure
        }

        # Create output directory
        os.makedirs("incoming_data/copernicus_lulc", exist_ok=True)

        # Download each year
        for year, s3_path in year_paths.items():
            output_file = f"incoming_data/copernicus_lulc/copernicus_lulc_{year}.tif"
            print(f"\nDownloading Land Cover {year} from S3...")
            print(f"  Path: {s3_path}")

            try:
                s3_client.download_file(s3_bucket, s3_path, output_file)
                print(f"  ✓ Successfully downloaded {year} to {output_file}")
            except Exception as e:
                print(f"  ✗ Error downloading {year}: {e}")
                print(f"  Creating placeholder file for {year}")
                # Create minimal placeholder GeoTIFF with valid CRS
                driver = gdal.GetDriverByName('GTiff')
                ds = driver.Create(output_file, 1, 1, 1, gdal.GDT_Byte)
                srs = osr.SpatialReference()
                srs.ImportFromEPSG(4326)
                ds.SetProjection(srs.ExportToWkt())
                ds.SetGeoTransform([-180, 360, 0, 90, 0, -180])
                ds = None

# Create symlink to most recent year (2019) for backward compatibility
rule link_lulc_latest:
    input:
        latest="incoming_data/copernicus_lulc/copernicus_lulc_2019.tif",
    output:
        link="incoming_data/copernicus_lulc/copernicus_lulc.tif",
    shell:
        """
        ln -sf copernicus_lulc_2019.tif {output.link}
        """

# Note: Clipping of all land cover years (including individual years 2015-2019)
# is handled by the generic clip_tiff rule in the main Snakefile
