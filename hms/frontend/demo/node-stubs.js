// Stand-ins for Node modules the backend imports (file storage is not available in the demo)
export const resolve = (...p) => p.join('/');
export const join = (...p) => p.join('/');
export const dirname = (p) => p.split('/').slice(0, -1).join('/');
export const mkdir = async () => {};
export const writeFile = async () => {};
export default { resolve, join, dirname, mkdir, writeFile };
