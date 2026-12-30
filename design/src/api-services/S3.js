import { PutObjectCommand, S3Client } from "@aws-sdk/client-s3";
import { fromCognitoIdentityPool } from "@aws-sdk/credential-providers";

/**
 * @param {string} region
 * @param {string} id a pool ID, with or without its region prefix
 * @return {string} the full pool ID
 */
function poolId(region, id) {
  return String(id).includes(":") ? id : region + ":" + id;
}

/**
 * Description: a wrapper for the AWS S3 SDK
 * @constructor
 */
function S3() {
  this.type = "S3";

  const region = process.env.VUE_APP_AWS_REGION;

  this.client = new S3Client({
    region,
    // Only add checksums where S3 demands them, which keeps the headers that
    // the bucket's CORS rules must allow to a minimum
    requestChecksumCalculation: "WHEN_REQUIRED",
    credentials: fromCognitoIdentityPool({
      clientConfig: { region },
      identityPoolId: poolId(region, process.env.VUE_APP_AWS_IDENTITY_POOL_ID),
    }),
  });
}

Object.assign(S3.prototype, {
  constructor: S3,

  isS3: true,

  upload: function (blob, name) {
    const bucket = process.env.VUE_APP_S3_BUCKET_NAME;
    const region = process.env.VUE_APP_AWS_REGION;
    const command = new PutObjectCommand({
      Bucket: bucket,
      Key: name,
      Body: JSON.stringify(blob),
      ACL: "public-read",
    });

    // A dot in the bucket name would not match the certificate as a subdomain
    const base = bucket.includes(".")
      ? `https://s3.${region}.amazonaws.com/${bucket}`
      : `https://${bucket}.s3.${region}.amazonaws.com`;

    return this.client.send(command).then(({ ETag }) => ({
      Location: `${base}/${name}`,
      Bucket: bucket,
      Key: name,
      ETag,
    }));
  },
});

export { S3, poolId };
