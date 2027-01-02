export class Failure extends Error {
    detail;
    constructor(detail) {
        super(detail.message);
        this.detail = detail;
    }
}
export const LIMITS = {
    bytes: 64 * 1024,
    nodes: 500,
    edges: 1000,
    subgraphs: 200,
    cases: 200,
    steps: 20_000,
};
